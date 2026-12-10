///|
fn positive(text : String) -> Int64 raise {
  let n = @string.parse_int64(text, radix=10) catch {
    _ => fail("expected a positive integer, got '\{text}'")
  }
  guard n > 0L else { fail("expected a positive integer, got '\{text}'") }
  n
}

///|
/// Record numbers match verify diagnostics. Only read through the requested record.
async fn extract(path : String, index : Int64, output : String) -> Unit {
  let reader = Reader::open(path)
  defer reader.file.close()
  while reader.next() is Some(data) {
    if reader.count == index {
      let file = @fs.open(output, mode=WriteOnly, create_mode=CreateNew)
      let mut complete = false
      defer {
        file.close()
        if !complete {
          @fs.remove(output, allow_missing=true)
        }
      }
      file.write(data)
      complete = true
      return
    }
  }
  fail("\{path}: requested record \{index}, found only \{reader.count}")
}
