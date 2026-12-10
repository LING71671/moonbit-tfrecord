///|
// Reflected Castagnoli polynomial. The TFRecord mask is applied after the CRC.
let table : FixedArray[UInt32] = FixedArray::makei(256, fn(i) {
  let mut value = i.reinterpret_as_uint()
  for _ in 0..<8 {
    value = if (value & 1U) == 1U {
      (value >> 1) ^ 0x82f63b78U
    } else {
      value >> 1
    }
  }
  value
})

///|
fn crc32c(data : BytesView) -> UInt32 {
  let mut crc = 0xffffffffU
  for byte in data {
    let index = ((crc ^ byte.to_uint()) & 255U).reinterpret_as_int()
    crc = table[index] ^ (crc >> 8)
  }
  crc.lnot()
}

///|
fn masked_crc(data : BytesView) -> UInt32 {
  let crc = crc32c(data)
  ((crc >> 15) | (crc << 17)) + 0xa282ead8U
}

///|
fn read_u32(data : BytesView) -> UInt32 {
  let mut n = 0U
  for i in 0..<4 {
    n = n | (data[i].to_uint() << (8 * i))
  }
  n
}

///|
pub const MAX_PAYLOAD : Int32 = 64 * 1024 * 1024

///|
/// Verify the length checksum and limit before allocating a record buffer.
pub fn payload_size(header : BytesView) -> Result[Int32, String] {
  guard header.length() == 12 else { return Err("truncated header") }
  guard read_u32(header[8:]) == masked_crc(header[:8]) else {
    return Err("length CRC32C mismatch")
  }
  let high = read_u32(header[4:8])
  let low = read_u32(header[:4])
  guard high == 0U && low <= MAX_PAYLOAD.reinterpret_as_uint() else {
    return Err("payload exceeds 64 MiB limit")
  }
  Ok(low.reinterpret_as_int())
}

///|
/// Verify the payload against the four bytes that follow it on disk.
pub fn check_payload(
  data : BytesView,
  trailer : BytesView,
) -> Result[Unit, String] {
  guard trailer.length() == 4 else { return Err("truncated checksum") }
  guard read_u32(trailer) == masked_crc(data) else {
    return Err("payload CRC32C mismatch")
  }
  Ok(())
}
