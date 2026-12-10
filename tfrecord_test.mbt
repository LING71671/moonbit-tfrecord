///|
test "frame lengths and payloads round trip" {
  for payload in [b"", b"\xff\x00", b"hello", Bytes::make(65537, 0x5a)] {
    let record = @tfrecord.encode(payload).unwrap()
    let n = payload.length()
    assert_eq(@tfrecord.payload_size(record[:12]), Ok(n))
    assert_eq(record[12:12 + n].to_owned(), payload)
    assert_eq(
      @tfrecord.check_payload(record[12:12 + n], record[12 + n:]),
      Ok(()),
    )
  }
}
