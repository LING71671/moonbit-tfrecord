"""Use TensorFlow itself as both the producer and the downstream consumer."""
import os
import tempfile
from pathlib import Path

os.environ.setdefault("TF_CPP_MIN_LOG_LEVEL", "2")
os.environ.setdefault("TF_NUM_INTEROP_THREADS", "1")
os.environ.setdefault("TF_NUM_INTRAOP_THREADS", "1")

import tensorflow as tf

from cli import ROOT, cli


def example(index):
    fields = {
        "label": tf.train.Feature(int64_list=tf.train.Int64List(value=[index - 1])),
        "score": tf.train.Feature(float_list=tf.train.FloatList(value=[index / 4])),
        "tag": tf.train.Feature(bytes_list=tf.train.BytesList(value=[b"\0", b"sample"])),
    }
    message = tf.train.Example(features=tf.train.Features(feature=fields))
    return message.SerializeToString(deterministic=True)


def tensorflow_read(paths):
    return list(tf.data.TFRecordDataset([str(p) for p in paths]).as_numpy_iterator())


def compare(root):
    fixture = ROOT / "examples/labels.tfrecord"
    labels = []
    for data in tensorflow_read([fixture]):
        features = tf.train.Example.FromString(data).features.feature
        labels.append(features["label"].int64_list.value[0])
    assert labels == [0, 1, 1, 0, 2]
    samples = [example(i) for i in range(5)]
    source = root / "tf-writer.tfrecord"
    with tf.io.TFRecordWriter(str(source)) as writer:
        for payload in samples:
            writer.write(payload)
    assert "OK 5 records" in cli("verify", source)
    raw = []
    for number, payload in enumerate(samples, 1):
        path = root / f"example-{number}.pb"
        cli("extract", source, number, path)
        assert path.read_bytes() == payload
        raw.append(path)
    packed = root / "moon-writer.tfrecord"
    cli("pack", packed, *raw)
    assert tensorflow_read([packed]) == samples
    assert packed.read_bytes() == source.read_bytes()
    parts = root / "by-two"
    cli("shard", source, 2, parts)
    paths = sorted(parts.glob("*.tfrecord"))
    assert len(paths) == 3
    assert tensorflow_read(paths) == samples
    joined = root / "joined.tfrecord"
    cli("merge", joined, *paths)
    assert tensorflow_read([joined]) == samples
    assert joined.read_bytes() == source.read_bytes()


if __name__ == "__main__":
    with tempfile.TemporaryDirectory(dir=ROOT / "_build") as folder:
        compare(Path(folder))
    print(f"TensorFlow {tf.__version__}: five Example payloads round-tripped in order.")
