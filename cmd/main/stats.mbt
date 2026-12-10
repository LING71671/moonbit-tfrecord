///|
/// Emit JSON only after every record has passed its checks.
async fn stats(path : String) -> Unit {
  let reader = Reader::open(path)
  defer reader.file.close()
  let mut min_size = @tfrecord.MAX_PAYLOAD
  let mut max_size = 0
  let mut empty = 0L
  while reader.next() is Some(data) {
    let n = data.length()
    min_size = min_size.min(n)
    max_size = max_size.max(n)
    if n == 0 {
      empty += 1L
    }
  }
  let payload_bytes = reader.offset - 16L * reader.count
  let smallest = if reader.count == 0L { "null" } else { min_size.to_string() }
  let largest = if reader.count == 0L { "null" } else { max_size.to_string() }
  println(
    "{\"records\":\{reader.count},\"file_bytes\":\{reader.offset},\"payload_bytes\":\{payload_bytes},\"empty_records\":\{empty},\"min_bytes\":\{smallest},\"max_bytes\":\{largest}}",
  )
}
