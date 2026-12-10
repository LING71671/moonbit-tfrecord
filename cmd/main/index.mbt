///|
/// Each line contains the byte offset and total frame size, matching tfrecord2idx.
async fn write_index(path : String, output : String) -> Unit {
  let reader = Reader::open(path)
  defer reader.file.close()
  let file = @fs.open(output, mode=WriteOnly, create_mode=CreateNew)
  let mut completed = false
  defer {
    file.close()
    if !completed {
      @fs.remove(output, allow_missing=true)
    }
  }
  let mut start = 0L
  while reader.next() is Some(_) {
    let length = reader.offset - start
    file.text.write("\{start} \{length}\n")
    start = reader.offset
  }
  completed = true
}
