import 'dart:io';
import 'dart:typed_data';

// Synthetic geometric fixtures only. No gallery files are read or overwritten.
void main(List<String> args) {
  if (args.length != 1 && !(args.length == 2 && args.last == '--trash')) {
    throw ArgumentError('Provide a new output directory and optional --trash');
  }
  final trash = args.length == 2;
  final output = Directory(args.first);
  if (output.existsSync()) throw StateError('Output directory already exists');
  output.createSync(recursive: true);
  const colors = [
    [220, 50, 50],
    [50, 170, 80],
    [50, 100, 220],
    [220, 170, 50],
    [150, 70, 200],
  ];
  for (var index = 1; index <= (trash ? 1 : 5); index++) {
    final pixels = BytesBuilder();
    for (var y = 0; y < 256; y++) {
      pixels.addByte(0);
      for (var x = 0; x < 256; x++) {
        pixels.add(
          (x ~/ (index * 12) + y ~/ 32).isOdd
              ? colors[index - 1]
              : [245, 245, 245],
        );
      }
    }
    final header = ByteData(13)
      ..setUint32(0, 256)
      ..setUint32(4, 256)
      ..setUint8(8, 8)
      ..setUint8(9, 2);
    final image = BytesBuilder()
      ..add([137, 80, 78, 71, 13, 10, 26, 10])
      ..add(chunk('IHDR', header.buffer.asUint8List()))
      ..add(chunk('IDAT', ZLibCodec().encode(pixels.takeBytes())))
      ..add(chunk('IEND', []));
    File(
      '${output.path}/${trash ? 'eng06_fixture' : 'eng05_fixture_$index'}.png',
    ).writeAsBytesSync(image.takeBytes());
  }
  stdout.writeln(
    trash
        ? 'Generated one synthetic trash fixture.'
        : 'Generated five synthetic PNG fixtures.',
  );
}

List<int> chunk(String name, List<int> payload) {
  final data = [...name.codeUnits, ...payload];
  var crc = 0xffffffff;
  for (final byte in data) {
    crc ^= byte;
    for (var bit = 0; bit < 8; bit++) {
      crc = (crc & 1) == 1 ? (crc >> 1) ^ 0xedb88320 : crc >> 1;
    }
  }
  final size = ByteData(4)..setUint32(0, payload.length);
  final checksum = ByteData(4)..setUint32(0, crc ^ 0xffffffff);
  return [
    ...size.buffer.asUint8List(),
    ...data,
    ...checksum.buffer.asUint8List(),
  ];
}
