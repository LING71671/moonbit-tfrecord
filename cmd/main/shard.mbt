///|
/// Write contiguous groups. Require a new directory so existing data is protected.
async fn shard(path : String, limit : Int64, directory : String) -> Unit {
  let reader = Reader::open(path)
  defer reader.file.close()
  @fs.mkdir(directory, allow_existing=false)
  let mut completed = false
  let mut parts = 0L
  defer (if !completed {
    for i in 0L..<parts {
      @fs.remove(part_path(directory, i), allow_missing=true)
    }
    @fs.remove(directory)
  })
  while reader.next() is Some(first) {
    let name = part_path(directory, parts)
    let part = @fs.open(name, mode=WriteOnly, create_mode=CreateNew)
    defer part.close()
    parts += 1L
    write_record(part, first)
    for i = 1L; i < limit; i = i + 1L {
      guard reader.next() is Some(payload) else { break }
      write_record(part, payload)
    }
  }
  completed = true
  println("Wrote \{reader.count} records in \{parts} shards")
}

///|
fn part_path(directory : String, number : Int64) -> String {
  let id = number.to_string().pad_start(8, '0')
  "\{directory}/part-\{id}.tfrecord"
}
