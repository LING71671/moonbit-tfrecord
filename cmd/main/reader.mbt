///|
priv struct Reader {
  file : @fs.File
  path : String
  mut count : Int64
  mut offset : Int64
}

///|
async fn Reader::open(path : String) -> Reader {
  let file = @fs.open(path, mode=ReadOnly)
  { file, path, count: 0L, offset: 0L, }
}

///|
async fn Reader::next(self : Reader) -> Bytes? {
  if self.file.peek() is None {
    return None
  }
  let position = "\{self.path}: record \{self.count + 1L} at byte \{self.offset}"
  let header = self.file.read_exactly(12) catch {
    _ => fail("\{position}: truncated or unreadable header")
  }
  let size = match @tfrecord.payload_size(header) {
    Ok(n) => n
    Err(msg) => fail("\{position}: \{msg}")
  }
  let data = self.file.read_exactly(size) catch {
    _ => fail("\{position}: truncated or unreadable payload")
  }
  let checksum = self.file.read_exactly(4) catch {
    _ => fail("\{position}: truncated or unreadable checksum")
  }
  if @tfrecord.check_payload(data, checksum) is Err(msg) {
    fail("\{position}: \{msg}")
  }
  self.count += 1L
  self.offset += size.to_int64() + 16L
  Some(data)
}
