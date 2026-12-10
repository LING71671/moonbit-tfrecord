# MoonTFRecord

用 MoonBit 在命令行检查、索引和重排未压缩的 TFRecord 数据集。可以在训练前找出损坏记录，在构建数据集时把一批小文件合并，或把大文件按记录数拆成可并行读取的分片。运行工具只需要 MoonBit。

## 用样例试跑

安装 [MoonBit 工具链](https://www.moonbitlang.com/download/)，在仓库根目录执行下列命令。开发时使用 MoonBit 1.0.0-rc1 和 Wasm 后端。

```sh
moon run cmd/main -- verify examples/labels.tfrecord
moon run cmd/main -- stats examples/labels.tfrecord
moon run cmd/main -- shard examples/labels.tfrecord 2 parts
```

第一条应显示 `OK 5 records, 170 bytes`。第二条给出下列统计。第三条创建 `parts` 目录，依次写出包含 2、2、1 条样本的三个文件。

```json
{"records":5,"file_bytes":170,"payload_bytes":90,"empty_records":0,"min_bytes":18,"max_bytes":18}
```

样例是手工构造的五条 `tf.train.Example`，整型特征 `label` 依次为 0、1、1、0、2。可用下面的命令重建原文件，并将第二条样本提取为原始的 Protobuf 字节。

```sh
moon run cmd/main -- merge joined.tfrecord parts/part-00000000.tfrecord parts/part-00000001.tfrecord parts/part-00000002.tfrecord
moon run cmd/main -- extract joined.tfrecord 2 example.pb
moon run cmd/main -- index joined.tfrecord joined.tfindex
```

所有写入命令都要求使用新路径。重复演示时请给输出文件和目录换名。

## 命令

| 用法 | 行为 |
| --- | --- |
| `verify FILE` | 逐条校验长度和数据的掩码 CRC32C，在第一个错误处报告记录号和起始字节偏移。 |
| `stats FILE` | 全部校验通过后打印 JSON，包括记录数、文件字节数、载荷字节数、空记录数和最小、最大载荷长度。空文件的最小值和最大值为 null。 |
| `index FILE OUTPUT` | 每行写入从 0 开始的帧偏移和含 16 字节开销的帧长度，空格分隔。 |
| `extract FILE INDEX OUTPUT` | 从第 1 条开始计数，校验至指定记录，导出该条载荷。 |
| `pack OUTPUT INPUT...` | 每个输入文件作为一条记录，按传参顺序写入。例如 `moon run cmd/main -- pack demo.tf README.md LICENSE`。 |
| `shard FILE RECORDS DIR` | 每片最多容纳给定数量的记录，保留原顺序，空文件生成空目录。 |
| `merge OUTPUT FILE...` | 逐片校验，按参数顺序合并，不对输入文件名排序。 |

工具逐条读取文件，单条载荷上限为 64 MiB。接收任意二进制载荷，校验范围为 TFRecord 封装层。压缩文件须先解压，字段含义由使用方按数据集的 schema 解释。文件读写或格式错误退出 1，命令用法错误退出 2。输入错误触发清理时会移除本次创建的未完成输出。

## 验证

```sh
moon check --deny-warn
moon test --deny-warn
moon build cmd/main --target wasm --release
python tests/cli.py
```

`tests/cli.py` 用 Python 标准库逐位计算 CRC32C，验证二进制往返、帧偏移、截断、校验和错误、超长记录、临时结果清理和已有文件保护。[持续集成](https://github.com/LING71671/moonbit-tfrecord/actions/workflows/check.yml) 还在 Linux 上运行以下互操作测试。

```sh
uv run --no-project --python 3.12 --with tensorflow-cpu==2.20.0 python tests/tensorflow_interop.py
```

测试用 TensorFlow 写入含字节、浮点与有符号整数特征的样本，交给 MoonTFRecord 提取、重新打包、分片和合并，再由 TensorFlow 逐条读回并核对载荷与顺序。

## 格式与许可

本项目按公开格式独立实现，采用 [Apache License 2.0](LICENSE)。记录封装和 Example 定义参考 TensorFlow（Apache-2.0），索引行格式参考 Python tfrecord（MIT）。[TFRecord 格式](https://www.tensorflow.org/tutorials/load_data/tfrecord) · [Example 定义](https://github.com/tensorflow/tensorflow/blob/master/tensorflow/core/example/example.proto) · [tfrecord2idx](https://github.com/vahidk/tfrecord/blob/main/tfrecord/tools/tfrecord2idx.py)
