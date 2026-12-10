///|
test "Castagnoli check value and TFRecord empty mask" {
  assert_eq(crc32c(b"123456789"), 0xe3069283U)
  assert_eq(masked_crc(b""), 0xa282ead8U)
}

///|
test "wire bytes for an empty record" {
  assert_eq(
    payload_size(b"\x00\x00\x00\x00\x00\x00\x00\x00\x29\x03\x98\x07"),
    Ok(0),
  )
  assert_eq(check_payload(b"", b"\xd8\xea\x82\xa2"), Ok(()))
}

///|
test "short reads and corrupted checksums" {
  assert_eq(payload_size(b"abc"), Err("truncated header"))
  assert_eq(payload_size(Bytes::make(12, 0)), Err("length CRC32C mismatch"))
  assert_eq(check_payload(b"x", b""), Err("truncated checksum"))
  assert_eq(
    check_payload(b"x", b"\xd8\xea\x82\xa2"),
    Err("payload CRC32C mismatch"),
  )
}
