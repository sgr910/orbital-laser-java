package dev.orbital.net;

import dev.orbital.OrbitalMod;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.DataInputStream;
import java.io.DataOutputStream;
import java.io.IOException;
import java.io.UncheckedIOException;
import java.nio.charset.StandardCharsets;
import java.util.zip.Deflater;
import java.util.zip.Inflater;
import net.minecraft.network.RegistryFriendlyByteBuf;
import net.minecraft.network.codec.StreamCodec;
import net.minecraft.network.protocol.common.custom.CustomPacketPayload;

/**
 * The mod's two packets: everything between a player's client and the copy of the original mod the server runs for them
 * goes as one of these, an opcode and its fields (Fabric splits the big ones).
 */
public final class Wire {
	private Wire() {}

	// client to server
	public static final byte C_USE_START = 1, C_USE_STOP = 2, C_KEY = 3, C_CLICK = 4, C_CLOSED = 5, C_TYPED = 6, C_AIM = 7,
			C_CURSOR = 8, C_ATLAS = 9, C_CARRY = 10, C_RESOURCES = 11, C_FRAME = 12;
	// server to client
	public static final byte S_CLAIM = 1, S_UI_SHOW = 2, S_UI_CLOSE = 3, S_HUD = 4, S_PASS = 5, S_PARAMS = 6, S_DATA = 7,
			S_CLEAR = 8, S_SHAKE = 9, S_HAND = 10, S_CARRY = 11, S_PUSH = 12, S_ATLAS_ASK = 13, S_ATLAS_NAMES = 14, S_SOUND = 15;

	public static final int MAX = 16 << 20;

	public record ToServer(byte[] body) implements CustomPacketPayload {
		public static final Type<ToServer> TYPE = new Type<>(OrbitalMod.id("c2s"));
		public static final StreamCodec<RegistryFriendlyByteBuf, ToServer> CODEC = StreamCodec.of(
				(buf, v) -> buf.writeByteArray(v.body), buf -> new ToServer(buf.readByteArray(MAX)));

		@Override
		public Type<? extends CustomPacketPayload> type() {
			return TYPE;
		}
	}

	public record ToClient(byte[] body) implements CustomPacketPayload {
		public static final Type<ToClient> TYPE = new Type<>(OrbitalMod.id("s2c"));
		public static final StreamCodec<RegistryFriendlyByteBuf, ToClient> CODEC = StreamCodec.of(
				(buf, v) -> buf.writeByteArray(v.body), buf -> new ToClient(buf.readByteArray(MAX)));

		@Override
		public Type<? extends CustomPacketPayload> type() {
			return TYPE;
		}
	}

	/** A message being written. */
	public static final class Out {
		private final ByteArrayOutputStream bytes = new ByteArrayOutputStream();
		private final DataOutputStream d = new DataOutputStream(bytes);

		public Out(byte op) {
			b(op);
		}

		public Out b(int v) {
			try {
				d.writeByte(v);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
			return this;
		}

		public Out bool(boolean v) {
			return b(v ? 1 : 0);
		}

		public Out i(int v) {
			try {
				d.writeInt(v);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
			return this;
		}

		public Out l(long v) {
			try {
				d.writeLong(v);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
			return this;
		}

		public Out f(float v) {
			return i(Float.floatToRawIntBits(v));
		}

		public Out dbl(double v) {
			return l(Double.doubleToRawLongBits(v));
		}

		public Out s(String v) {
			byte[] b = (v == null ? "" : v).getBytes(StandardCharsets.UTF_8);
			i(b.length);
			try {
				d.write(b);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
			return this;
		}

		/** Words, deflated (the passes' tables are big and compress well). */
		public Out words(int[] w) {
			byte[] raw = new byte[w.length * 4];
			java.nio.ByteBuffer.wrap(raw).asIntBuffer().put(w);
			Deflater z = new Deflater(Deflater.BEST_SPEED);
			z.setInput(raw);
			z.finish();
			ByteArrayOutputStream o = new ByteArrayOutputStream(raw.length / 3 + 64);
			byte[] buf = new byte[65536];
			while (!z.finished()) {
				int n = z.deflate(buf);
				o.write(buf, 0, n);
			}
			z.end();
			i(w.length);
			byte[] c = o.toByteArray();
			i(c.length);
			try {
				d.write(c);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
			return this;
		}

		public byte[] bytes() {
			return bytes.toByteArray();
		}
	}

	/** A message being read. */
	public static final class In {
		private final DataInputStream d;
		public final byte op;

		public In(byte[] body) {
			d = new DataInputStream(new ByteArrayInputStream(body));
			op = (byte) b();
		}

		public int b() {
			try {
				return d.readByte();
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
		}

		public boolean bool() {
			return b() != 0;
		}

		public int i() {
			try {
				return d.readInt();
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
		}

		public long l() {
			try {
				return d.readLong();
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
		}

		public float f() {
			return Float.intBitsToFloat(i());
		}

		public double dbl() {
			return Double.longBitsToDouble(l());
		}

		public String s() {
			int n = i();
			if (n < 0 || n > MAX) {
				throw new IllegalStateException("bad string length " + n);
			}
			byte[] b = new byte[n];
			try {
				d.readFully(b);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
			return new String(b, StandardCharsets.UTF_8);
		}

		public int[] words() {
			int n = i(), c = i();
			if (n < 0 || n > (MAX >> 2) || c < 0 || c > MAX) {
				throw new IllegalStateException("bad table");
			}
			byte[] comp = new byte[c];
			try {
				d.readFully(comp);
			} catch (IOException e) {
				throw new UncheckedIOException(e);
			}
			byte[] raw = new byte[n * 4];
			Inflater z = new Inflater();
			z.setInput(comp);
			try {
				int off = 0;
				while (off < raw.length && !z.finished()) {
					int k = z.inflate(raw, off, raw.length - off);
					if (k == 0 && (z.needsInput() || z.needsDictionary())) {
						break;
					}
					off += k;
				}
			} catch (java.util.zip.DataFormatException e) {
				throw new IllegalStateException(e);
			} finally {
				z.end();
			}
			int[] w = new int[n];
			java.nio.ByteBuffer.wrap(raw).asIntBuffer().get(w);
			return w;
		}
	}
}
