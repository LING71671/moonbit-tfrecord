///|
async fn write_record(file : @fs.File, data : Bytes) -> Unit {
  match @tfrecord.encode(data) {
    Ok(record) => file.write(record)
    Err(msg) => fail(msg)
  }
}

///|
priv enum InputKind {
  RawFiles
  Shards
}

///|
async fn combine(
  output : String,
  paths : ArrayView[String],
  kind : InputKind,
) -> Unit {
  let file = @fs.open(output, mode=WriteOnly, create_mode=CreateNew)
  let mut complete = false
  defer {
    file.close()
    if !complete {
      @fs.remove(output, allow_missing=true)
    }
  }
  for path in paths {
    match kind {
      RawFiles => {
        let input = @fs.open(path, mode=ReadOnly)
        defer input.close()
        let size = input.size()
        guard size <= @tfrecord.MAX_PAYLOAD.to_int64() else {
          fail("\{path}: payload exceeds 64 MiB limit")
        }
        write_record(file, input.read_exactly(size.to_int()))
      }
      Shards => {
        let reader = Reader::open(path)
        defer reader.file.close()
        while reader.next() is Some(payload) {
          write_record(file, payload)
        }
      }
    }
  }
  complete = true
}
