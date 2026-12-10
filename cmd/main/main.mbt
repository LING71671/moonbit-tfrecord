///|
async fn run(args : ArrayView[String]) -> Unit {
  match args {
    ["verify", path] => {
      let reader = Reader::open(path)
      defer reader.file.close()
      while reader.next() is Some(_) {

      }
      println("OK \{reader.count} records, \{reader.offset} bytes")
    }
    ["pack", output, first, .. more] =>
      combine(output, [first, ..more], RawFiles)
    ["merge", output, first, .. more] =>
      combine(output, [first, ..more], Shards)
    ["stats", path] => stats(path)
    ["extract", path, index, output] => extract(path, positive(index), output)
    ["shard", path, limit, directory] => shard(path, positive(limit), directory)
    ["index", path, output] => write_index(path, output)
    _ => {
      @stdio.stderr.text.write(
        "Usage: moon run cmd/main -- verify FILE | stats FILE | index FILE OUTPUT | pack OUTPUT INPUT... | merge OUTPUT FILE... | extract FILE INDEX OUTPUT | shard FILE RECORDS DIR\n",
      )
      @env.exit(2)
    }
  }
}

///|
async fn main {
  run(@env.args()[1:]) catch {
    err => {
      @stdio.stderr.text.write("\{err}\n")
      @env.exit(1)
    }
  }
}
