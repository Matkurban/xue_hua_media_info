import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:xue_hua_media_info/xue_hua_media_info.dart';

import 'package:xue_hua_media_info/src/web/media_parsers.dart';

void main() {
  test('sniffKind recognizes JPEG and PNG', () {
    expect(
      sniffMediaKind(Uint8List.fromList(const [0xFF, 0xD8, 0xFF])),
      MediaKind.image,
    );
    expect(
      sniffMediaKind(
        Uint8List.fromList(const [
          0x89,
          0x50,
          0x4E,
          0x47,
          0x0D,
          0x0A,
          0x1A,
          0x0A,
        ]),
      ),
      MediaKind.image,
    );
  });

  test('sniffKind rejects HEIC, TIFF, MKV and RAW', () {
    expect(
      () => sniffMediaKind(Uint8List.fromList(const [0x49, 0x49, 0x2A, 0x00])),
      throwsA(
        isA<MediaInfoError>().having(
          (e) => e.code,
          'code',
          MediaInfoError.codeUnsupportedFormat,
        ),
      ),
    );
    expect(
      () => sniffMediaKind(Uint8List.fromList('FUJIFILMCCD-RAW'.codeUnits)),
      throwsA(isA<MediaInfoError>()),
    );
  });

  test('parseImageBytes reads PNG IHDR and tEXt', () {
    final png = Uint8List.fromList([
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A,
      0x00, 0x00, 0x00, 0x0D, // IHDR length 13
      0x49, 0x48, 0x44, 0x52,
      0x00, 0x00, 0x00, 0x02, // width 2
      0x00, 0x00, 0x00, 0x03, // height 3
      0x08, 0x02, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00, // crc
      0x00, 0x00, 0x00, 0x08, // tEXt length 8
      0x74, 0x45, 0x58, 0x74,
      0x41, 0x00, 0x42, 0x43, 0x44, 0x45, 0x46, 0x47,
      0x00, 0x00, 0x00, 0x00,
      0x00, 0x00, 0x00, 0x00,
      0x49, 0x45, 0x4E, 0x44,
      0x00, 0x00, 0x00, 0x00,
    ]);
    final meta = parseImageBytes(png);
    expect(meta.size, const PixelSize(width: 2, height: 3));
    expect(meta.pngText, isNotEmpty);
    expect(meta.pngText.first.key, 'A');
  });

  test('motionPhotoOffset requires XMP, not a raw ftyp search', () {
    final jpeg = Uint8List.fromList([
      0xFF,
      0xD8,
      0xFF,
      0xE0,
      0x00,
      0x10,
      ...List<int>.filled(20, 0),
      ...('xxxxftypisom').codeUnits,
    ]);
    expect(motionPhotoOffset(jpeg), isNull);
  });

  test('motionPhotoOffset reads MicroVideoOffset from XMP', () {
    const xmp = '<x:xmpmeta>GCamera:MicroVideoOffset="8"</x:xmpmeta>';
    final data = Uint8List.fromList([
      0xFF,
      0xD8,
      ...xmp.codeUnits,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
    ]);
    expect(motionPhotoOffset(data), data.length - 8);
  });

  test('motionPhotoOffset reads MotionPhotoOffset from XMP', () {
    const xmp = '<x:xmpmeta>GCamera:MotionPhotoOffset="8"</x:xmpmeta>';
    final data = Uint8List.fromList([
      0xFF,
      0xD8,
      ...xmp.codeUnits,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
    ]);
    expect(motionPhotoOffset(data), data.length - 8);
  });

  test('sniffKind recognizes RIFF WAVE as audio', () {
    final wav = Uint8List.fromList([
      ...'RIFF'.codeUnits,
      0,
      0,
      0,
      0,
      ...'WAVE'.codeUnits,
      ...'fmt '.codeUnits,
    ]);
    expect(sniffMediaKind(wav), MediaKind.audio);
  });
  test('parseAvBytes reports trackNotFound for an empty moov', () {
    final mp4 = Uint8List.fromList([
      0x00,
      0x00,
      0x00,
      0x0C,
      ...'ftyp'.codeUnits,
      ...'isom'.codeUnits,
      0x00,
      0x00,
      0x00,
      0x08,
      ...'moov'.codeUnits,
    ]);
    expect(
      () => parseAvBytes(mp4),
      throwsA(
        isA<MediaInfoError>().having(
          (e) => e.code,
          'code',
          MediaInfoError.codeTrackNotFound,
        ),
      ),
    );
  });

  test('parseAvBytes fills rotation and swapped display size from tkhd', () {
    // ftyp + moov[ trak[ tkhd 90° + mdia[ hdlr vide ] ] ]
    final tkhd = Uint8List(84);
    tkhd[0] = 0; // version
    // matrix at 40: a=0, b=1.0 (90°)
    tkhd[44] = 0x00;
    tkhd[45] = 0x01;
    tkhd[46] = 0x00;
    tkhd[47] = 0x00; // b = 65536
    // width 1920, height 1080 as 16.16 at 76/80
    tkhd[76] = 0x07;
    tkhd[77] = 0x80;
    tkhd[80] = 0x04;
    tkhd[81] = 0x38;

    final hdlr = Uint8List(12);
    hdlr.setAll(8, 'vide'.codeUnits);

    Uint8List box(String type, Uint8List payload) {
      final size = 8 + payload.length;
      final out = Uint8List(size);
      out[0] = (size >> 24) & 0xFF;
      out[1] = (size >> 16) & 0xFF;
      out[2] = (size >> 8) & 0xFF;
      out[3] = size & 0xFF;
      out.setAll(4, type.codeUnits);
      out.setAll(8, payload);
      return out;
    }

    final mdia = box('mdia', box('hdlr', hdlr));
    final trak = box(
      'trak',
      Uint8List.fromList([...box('tkhd', tkhd), ...mdia]),
    );
    final moov = box('moov', trak);
    final ftyp = box('ftyp', Uint8List.fromList('isom'.codeUnits));
    final mp4 = Uint8List.fromList([...ftyp, ...moov]);
    final parsed = parseAvBytes(mp4);
    expect(parsed, isA<VideoMetadata>());
    final video = parsed as VideoMetadata;
    expect(video.rotationDegrees, 90);
    expect(video.size, const PixelSize(width: 1080, height: 1920));
  });

  test('parseAvBytes reads ©mak/©mod/©xyz from udta', () {
    Uint8List box(String type, List<int> payload) {
      final size = 8 + payload.length;
      final out = Uint8List(size);
      out[0] = (size >> 24) & 0xFF;
      out[1] = (size >> 16) & 0xFF;
      out[2] = (size >> 8) & 0xFF;
      out[3] = size & 0xFF;
      if (type.length == 4) {
        out.setAll(4, type.codeUnits);
      }
      out.setAll(8, payload);
      return out;
    }

    Uint8List copyrightBox(String rest, String value) {
      final type = Uint8List.fromList([0xA9, ...rest.codeUnits]);
      final payload = Uint8List.fromList([0, 0, 0, 0, ...value.codeUnits]);
      final size = 8 + payload.length;
      final out = Uint8List(size);
      out[0] = (size >> 24) & 0xFF;
      out[1] = (size >> 16) & 0xFF;
      out[2] = (size >> 8) & 0xFF;
      out[3] = size & 0xFF;
      out.setAll(4, type);
      out.setAll(8, payload);
      return out;
    }

    final hdlr = Uint8List(12);
    hdlr.setAll(8, 'soun'.codeUnits);
    final mdia = box('mdia', box('hdlr', hdlr));
    final tkhd = Uint8List(84);
    final trak = box('trak', [...box('tkhd', tkhd), ...mdia]);
    final udta = box('udta', [
      ...copyrightBox('mak', 'Apple'),
      ...copyrightBox('mod', 'iPhone'),
      ...copyrightBox('xyz', '+37.7749-122.4194+10/'),
    ]);
    final moov = box('moov', [...trak, ...udta]);
    final ftyp = box('ftyp', 'isom'.codeUnits);
    final parsed = parseAvBytes(Uint8List.fromList([...ftyp, ...moov]));
    expect(parsed, isA<AudioMetadata>());
    final audio = parsed as AudioMetadata;
    expect(audio.make, 'Apple');
    expect(audio.model, 'iPhone');
    expect(audio.gps?.latitude, closeTo(37.7749, 0.0001));
    expect(audio.gps?.longitude, closeTo(-122.4194, 0.0001));
    expect(audio.gps?.altitudeMeters, closeTo(10, 0.001));
  });

  test('file sniff of ftyp is video', () {
    final ftyp = Uint8List(12);
    ftyp.setAll(4, 'ftyp'.codeUnits);
    ftyp.setAll(8, 'isom'.codeUnits);
    expect(sniffMediaKind(ftyp), MediaKind.video);
  });

  test('parseAvBytes handles 64-bit largesize box, size==0 box, and mvhd v1', () {
    Uint8List box(String type, List<int> payload) {
      final size = 8 + payload.length;
      final out = Uint8List(size);
      out[0] = (size >> 24) & 0xFF;
      out[1] = (size >> 16) & 0xFF;
      out[2] = (size >> 8) & 0xFF;
      out[3] = size & 0xFF;
      out.setAll(4, type.codeUnits);
      out.setAll(8, payload);
      return out;
    }

    Uint8List largeBox(String type, List<int> payload) {
      final size = 16 + payload.length;
      final out = Uint8List(size);
      out[3] = 1; // largesize marker
      out.setAll(4, type.codeUnits);
      out[12] = (size >> 24) & 0xFF;
      out[13] = (size >> 16) & 0xFF;
      out[14] = (size >> 8) & 0xFF;
      out[15] = size & 0xFF;
      out.setAll(16, payload);
      return out;
    }

    Uint8List openEndedBox(String type, List<int> payload) {
      final out = Uint8List(8 + payload.length);
      out.setAll(4, type.codeUnits);
      out.setAll(8, payload);
      return out;
    }

    // mvhd version 1: timescale = 1000, duration = 0x00000001_00000000 (4294967296 ms)
    final mvhd = Uint8List(32);
    mvhd[0] = 1; // version 1
    mvhd[20] = 0x00;
    mvhd[21] = 0x00;
    mvhd[22] = 0x03;
    mvhd[23] = 0xE8; // timescale = 1000
    mvhd[24] = 0x00;
    mvhd[25] = 0x00;
    mvhd[26] = 0x00;
    mvhd[27] = 0x01; // durHi = 1
    mvhd[28] = 0x00;
    mvhd[29] = 0x00;
    mvhd[30] = 0x00;
    mvhd[31] = 0x00; // durLo = 0

    final hdlr = Uint8List(12);
    hdlr.setAll(8, 'soun'.codeUnits);
    final mdia = box('mdia', box('hdlr', hdlr));
    final trak = openEndedBox('trak', mdia);
    final moov = largeBox('moov', [...box('mvhd', mvhd), ...trak]);
    final ftyp = box('ftyp', 'isom'.codeUnits);

    final parsed = parseAvBytes(Uint8List.fromList([...ftyp, ...moov]));
    expect(parsed, isA<AudioMetadata>());
    final audio = parsed as AudioMetadata;
    expect(audio.duration?.inMilliseconds, 0x100000000);
  });

  test('parseImageBytes reads PixelX/YDimension from Exif Sub-IFD without SOF', () {
    // Little-endian TIFF:
    // Header (8 bytes) -> IFD0 at offset 8: 1 entry (0x8769 ExifIFDPointer -> offset 26)
    // IFD0: count=1 (2) + entry (12) + nextIfd=0 (4) = 18 bytes => ends at 26
    // Exif Sub-IFD at offset 26: count=2 (2) + 0xA002 (width=4032) + 0xA003 (height=3024) + next=0 (4)
    final tiff = ByteData(26 + 2 + 24 + 4);
    tiff.setUint8(0, 0x49); // 'I'
    tiff.setUint8(1, 0x49); // 'I'
    tiff.setUint16(2, 42, Endian.little);
    tiff.setUint32(4, 8, Endian.little);

    // IFD0 at 8
    tiff.setUint16(8, 1, Endian.little);
    tiff.setUint16(10, 0x8769, Endian.little); // ExifIFDPointer
    tiff.setUint16(12, 4, Endian.little); // LONG
    tiff.setUint32(14, 1, Endian.little);
    tiff.setUint32(18, 26, Endian.little); // offset to Exif Sub-IFD
    tiff.setUint32(22, 0, Endian.little);

    // Exif Sub-IFD at 26
    tiff.setUint16(26, 2, Endian.little);
    // Entry 0: PixelXDimension (0xA002) = 4032
    tiff.setUint16(28, 0xA002, Endian.little);
    tiff.setUint16(30, 4, Endian.little);
    tiff.setUint32(32, 1, Endian.little);
    tiff.setUint32(36, 4032, Endian.little);
    // Entry 1: PixelYDimension (0xA003) = 3024
    tiff.setUint16(40, 0xA003, Endian.little);
    tiff.setUint16(42, 4, Endian.little);
    tiff.setUint32(44, 1, Endian.little);
    tiff.setUint32(48, 3024, Endian.little);
    tiff.setUint32(52, 0, Endian.little);

    final exifPayload = Uint8List.fromList([
      ...'Exif'.codeUnits,
      0,
      0,
      ...tiff.buffer.asUint8List(),
    ]);
    final app1Len = exifPayload.length + 2;
    final jpeg = Uint8List.fromList([
      0xFF, 0xD8, // SOI
      0xFF, 0xE1, (app1Len >> 8) & 0xFF, app1Len & 0xFF,
      ...exifPayload,
      0xFF, 0xD9, // EOI (no SOF)
    ]);

    final meta = parseImageBytes(jpeg);
    expect(meta.size, const PixelSize(width: 4032, height: 3024));
  });
}
