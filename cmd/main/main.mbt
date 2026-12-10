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
    _ => {
      @stdio.stderr.text.write("Usage: moon run cmd/main -- verify FILE\n")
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
