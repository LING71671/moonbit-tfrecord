///|
/// Encode a single record. Arbitrary bytes are preserved, including empty values.
pub fn encode(payload : BytesView) -> Result[Bytes, String] {
  guard payload.length() <= MAX_PAYLOAD else {
    return Err("payload exceeds 64 MiB limit")
  }
  let length = payload.length().to_uint64().to_le_bytes()
  let buf = @buffer.Buffer(capacity=payload.length() + 16)
  buf.write_bytesview(length)
  buf.write_uint_le(masked_crc(length))
  buf.write_bytesview(payload)
  buf.write_uint_le(masked_crc(payload))
  Ok(buf.to_bytes())
}
