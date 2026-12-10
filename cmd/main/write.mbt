///|
async fn write_record(file : @fs.File, data : Bytes) -> Unit {
  match @tfrecord.encode(data) {
    Ok(record) => file.write(record)
    Err(msg) => fail(msg)
  }
}

///|
async fn pack(
  output : String,
  first : String,
  more : ArrayView[String],
) -> Unit {
  let file = @fs.open(output, mode=WriteOnly, create_mode=CreateNew)
  let mut complete = false
  defer {
    file.close()
    if !complete {
      @fs.remove(output, allow_missing=true)
    }
  }
  for path in [first, ..more] {
    let input = @fs.open(path, mode=ReadOnly)
    defer input.close()
    let size = input.size()
    guard size <= @tfrecord.MAX_PAYLOAD.to_int64() else {
      fail("\{path}: payload exceeds 64 MiB limit")
    }
    write_record(file, input.read_exactly(size.to_int()))
  }
  complete = true
}
