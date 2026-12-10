///|
let usage =
  #|MoonTFRecord — uncompressed TFRecord files
  #|Usage: moon run cmd/main -- COMMAND [arguments]
  #|  verify FILE                Validate every frame and both CRCs
  #|  stats FILE                 Print JSON size statistics
  #|  index FILE OUTPUT          Save byte offsets and frame lengths
  #|  extract FILE INDEX OUTPUT  Copy a raw payload (first record is 1)
  #|  pack OUTPUT INPUT...       Encode one record per input file
  #|  shard FILE RECORDS DIR     Split into a new directory, in input order
  #|  merge OUTPUT FILE...       Join validated TFRecord shards in order
  #|
  #|Each payload may contain up to 64 MiB. Choose new output paths.

///|
async fn run(args : ArrayView[String]) -> Unit {
  match args {
    ["--help"] | ["-h"] | ["help"] => println(usage)
    ["verify", path] => {
      let reader = Reader::open(path)
      defer reader.file.close()
      while reader.next() is Some(_) {
        // Reader::next checks each complete frame before updating the counters.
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
      @stdio.stderr.text.write(usage + "\n")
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
