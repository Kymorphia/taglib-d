/// Unit tests for TagFile.fileType() and TagFile.tagTypes()
module taglib.file_type_tests;

version (unittest)
{
  import std.base64 : Base64;
  import std.conv : to;
  import std.file : append, mkdirRecurse, read, rmdirRecurse, tempDir, write;
  import std.path : buildPath;
  import std.process : thisProcessID;

  import taglib.id3v2_tests : aiffData, mp3Data, wavData;
  import taglib.tag_file;

  // Small audio files made with ffmpeg (silence), stored as Base64
  enum flacB64 =
    "ZkxhQwAAACIAwADAAAAMAAAMAfQA8AAAAFDLQV4FuFvjFJSuG8IzvrWLhAAALAwAAABMYXZmNjEu" ~
    "Ny4xMDMBAAAAFAAAAGVuY29kZXI9TGF2ZjYxLjcuMTAz//hkCABPCQAAAHyn";

  enum flacNoCommentB64 =
    "ZkxhQ4AAACIAwADAAAAMAAAMAfQA8AAAAFDLQV4FuFvjFJSuG8IzvrWL//hkCABPCQAAAHyn";

  enum vorbisB64 =
    "T2dnUwACAAAAAAAAAABDa77qAAAAAGNm63IBHgF2b3JiaXMAAAAAAUAfAAAAAAAAgFcAAAAAAACZ" ~
    "AU9nZ1MAAAAAAAAAAAAAQ2u+6gEAAAA9hpXHCz////////////+1A3ZvcmJpcwwAAABMYXZmNjEu" ~
    "Ny4xMDMBAAAAHwAAAGVuY29kZXI9TGF2YzYxLjE5LjEwMSBsaWJ2b3JiaXMBBXZvcmJpcxJCQ1YB" ~
    "AAABAAxSFCElGVNKYwiVUlIpBR1jUFtHHWPUOUYhZBBTiEkZpXtPKpVYSsgRUlgpRR1TTFNJlVKW" ~
    "KUUdYxRTSCFT1jFloXMUS4ZJCSVsTa50FkvomWOWMUYdY85aSp1j1jFFHWNSUkmhcxg6ZiVkFDpG" ~
    "xehifDA6laJCKL7H3lLpLYWKW4q91xpT6y2EGEtpwQhhc+211dxKasUYY4wxxsXiUyiC0JBVAAAB" ~
    "AABABAFCQ1YBAAoAAMJQDEVRgNCQVQBABgCAABRFcRTHcRxHkiTLAkJDVgEAQAAAAgAAKI7hKJIj" ~
    "SZJkWZZlWZameZaouaov+64u667t6roOhIasBADIAAAYhiGH3knMkFOQSSYpVcw5CKH1DjnlFGTS" ~
    "UsaYYoxRzpBTDDEFMYbQKYUQ1E45pQwiCENInWTOIEs96OBi5zgQGrIiAIgCAACMQYwhxpBzDEoG" ~
    "IXKOScggRM45KZ2UTEoorbSWSQktldYi55yUTkompbQWUsuklNZCKwUAAAQ4AAAEWAiFhqwIAKIA" ~
    "ABCDkFJIKcSUYk4xh5RSjinHkFLMOcWYcowx6CBUzDHIHIRIKcUYc0455iBkDCrmHIQMMgEAAAEO" ~
    "AAABFkKhISsCgDgBAIMkaZqlaaJoaZooeqaoqqIoqqrleabpmaaqeqKpqqaquq6pqq5seZ5peqao" ~
    "qp4pqqqpqq5rqqrriqpqy6ar2rbpqrbsyrJuu7Ks256qyrapurJuqq5tu7Js664s27rkearqmabr" ~
    "eqbpuqrr2rLqurLtmabriqor26bryrLryratyrKua6bpuqKr2q6purLtyq5tu7Ks+6br6rbqyrqu" ~
    "yrLu27au+7KtC7vourauyq6uq7Ks67It67Zs20LJ81TVM03X9UzTdVXXtW3VdW1bM03XNV1XlkXV" ~
    "dWXVlXVddWVb90zTdU1XlWXTVWVZlWXddmVXl0XXtW1Vln1ddWVfl23d92VZ133TdXVblWXbV2VZ" ~
    "92Vd94VZt33dU1VbN11X103X1X1b131htm3fF11X11XZ1oVVlnXf1n1lmHWdMLqurqu27OuqLOu+" ~
    "ruvGMOu6MKy6bfyurQvDq+vGseu+rty+j2rbvvDqtjG8um4cu7Abv+37xrGpqm2brqvrpivrumzr" ~
    "vm/runGMrqvrqiz7uurKvm/ruvDrvi8Mo+vquirLurDasq/Lui4Mu64bw2rbwu7aunDMsi4Mt+8r" ~
    "x68LQ9W2heHVdaOr28ZvC8PSN3a+AACAAQcAgAATykChISsCgDgBAAYhCBVjECrGIIQQUgohpFQx" ~
    "BiFjDkrGHJQQSkkhlNIqxiBkjknIHJMQSmiplNBKKKWlUEpLoZTWUmotptRaDKG0FEpprZTSWmop" ~
    "ttRSbBVjEDLnpGSOSSiltFZKaSlzTErGoKQOQiqlpNJKSa1lzknJoKPSOUippNJSSam1UEproZTW" ~
    "SkqxpdJKba3FGkppLaTSWkmptdRSba21WiPGIGSMQcmck1JKSamU0lrmnJQOOiqZg5JKKamVklKs" ~
    "mJPSQSglg4xKSaW1kkoroZTWSkqxhVJaa63VmFJLNZSSWkmpxVBKa621GlMrNYVQUgultBZKaa21" ~
    "VmtqLbZQQmuhpBZLKjG1FmNtrcUYSmmtpBJbKanFFluNrbVYU0s1lpJibK3V2EotOdZaa0ot1tJS" ~
    "jK21mFtMucVYaw0ltBZKaa2U0lpKrcXWWq2hlNZKKrGVklpsrdXYWow1lNJiKSm1kEpsrbVYW2w1" ~
    "ppZibLHVWFKLMcZYc0u11ZRai621WEsrNcYYa2415VIAAMCAAwBAgAlloNCQlQBAFAAAYAxjjEFo" ~
    "FHLMOSmNUs45JyVzDkIIKWXOQQghpc45CKW01DkHoZSUQikppRRbKCWl1losAACgwAEAIMAGTYnF" ~
    "AQoNWQkARAEAIMYoxRiExiClGIPQGKMUYxAqpRhzDkKlFGPOQcgYc85BKRljzkEnJYQQQimlhBBC" ~
    "KKWUAgAAChwAAAJs0JRYHKDQkBUBQBQAAGAMYgwxhiB0UjopEYRMSielkRJaCylllkqKJcbMWomt" ~
    "xNhICa2F1jJrJcbSYkatxFhiKgAA7MABAOzAQig0ZCUAkAcAQBijFGPOOWcQYsw5CCE0CDHmHIQQ" ~
    "Ksaccw5CCBVjzjkHIYTOOecghBBC55xzEEIIoYMQQgillNJBCCGEUkrpIIQQQimldBBCCKGUUgoA" ~
    "ACpwAAAIsFFkc4KRoEJDVgIAeQAAgDFKOSclpUYpxiCkFFujFGMQUmqtYgxCSq3FWDEGIaXWYuwg" ~
    "pNRajLV2EFJqLcZaQ0qtxVhrziGl1mKsNdfUWoy15tx7ai3GWnPOuQAA3AUHALADG0U2JxgJKjRk" ~
    "JQCQBwBAIKQUY4w5h5RijDHnnENKMcaYc84pxhhzzjnnFGOMOeecc4wx55xzzjnGmHPOOeecc845" ~
    "56CDkDnnnHPQQeicc845CCF0zjnnHIQQCgAAKnAAAAiwUWRzgpGgQkNWAgDhAACAMZRSSimllFJK" ~
    "qKOUUkoppZRSAiGllFJKKaWUUkoppZRSSimllFJKKaWUUkoppZRSSimllFJKKaWUUkoppZRSSiml" ~
    "lFJKKaWUUkoppZRSSimllFJKKaWUUkoppZRSSimllFJKKaWUUkoppZRSSimllFJKKaWUUkoppZRS" ~
    "SimVUkoppZRSSimllFJKKaUAIN8KBwD/BxtnWEk6KxwNLjRkJQAQDgAAGMMYhIw5JyWlhjEIpXRO" ~
    "SkklNYxBKKVzElJKKYPQWmqlpNJSShmElGILIZWUWgqltFZrKam1lFIoKcUaS0qppdYy5ySkklpL" ~
    "rbaYOQelpNZaaq3FEEJKsbXWUmuxdVJSSa211lptLaSUWmstxtZibCWlllprqcXWWkyptRZbSy3G" ~
    "1mJLrcXYYosxxhoLAOBucACASLBxhpWks8LR4EJDVgIAIQEABDJKOeecgxBCCCFSijHnoIMQQggh" ~
    "REox5pyDEEIIIYSMMecghBBCCKGUkDHmHIQQQgghhFI65yCEUEoJpZRSSucchBBCCKWUUkoJIYQQ" ~
    "QiillFJKKSGEEEoppZRSSiklhBBCKKWUUkoppYQQQiillFJKKaWUEEIopZRSSimllBJCCKGUUkop" ~
    "pZRSQgillFJKKaWUUkooIYRSSimllFJKCSWUUkoppZRSSikhlFJKKaWUUkoppQAAgAMHAIAAI+gk" ~
    "o8oibDThwgMQAAAAAgACTACBAYKCUQgChBEIAAAAAAAIAPgAAEgKgIiIaOYMDhASFBYYGhweICIk" ~
    "AAAAAAAAAAAAAAAABE9nZ1MABFAAAAAAAAAAQ2u+6gIAAADq5PXJAgEBAAA=";

  enum opusB64 =
    "T2dnUwACAAAAAAAAAAAP2kTnAAAAANh6czsBE09wdXNIZWFkAQE4AUAfAAAAAABPZ2dTAAAAAAAA" ~
    "AAAAAA/aROcBAAAA5xivMwE9T3B1c1RhZ3MMAAAATGF2ZjYxLjcuMTAzAQAAAB0AAABlbmNvZGVy" ~
    "PUxhdmM2MS4xOS4xMDEgbGlib3B1c09nZ1MABPgEAAAAAAAAD9pE5wIAAADAEHiaAgMDmP/+mP/+";

  enum oggFlacB64 =
    "T2dnUwACAAAAAAAAAAAra57MAAAAANLrj1cBM39GTEFDAQAAAWZMYUMAAAAiAkACQAAAAAAElQH0" ~
    "APAAAAAAAAAAAAAAAAAAAAAAAAAAAE9nZ1MAAAAAAAAAAAAAK2uezAEAAAAjhR8mATaEAAAyDAAA" ~
    "AExhdmY2MS43LjEwMwEAAAAaAAAAZW5jb2Rlcj1MYXZjNjEuMTkuMTAxIGZsYWNPZ2dTAARQAAAA" ~
    "AAAAACtrnswCAAAA/63n6gEM//hkCABPCQAAAHyn";

  enum m4aB64 =
    "AAAAHGZ0eXBNNEEgAAACAE00QSBpc29taXNvMgAAAAhmcmVlAAAAIW1kYXTeAgBMYXZjNjEuMTku" ~
    "MTAxAAIwQA4BGCAHAAADAm1vb3YAAABsbXZoZAAAAAAAAAAAAAAAAAAAA+gAAAAKAAEAAAEAAAAA" ~
    "AAAAAAAAAAABAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAAAAAA" ~
    "AAAAAAAAAAAAAAAAAAIAAAItdHJhawAAAFx0a2hkAAAAAwAAAAAAAAAAAAAAAQAAAAAAAAAKAAAA" ~
    "AAAAAAAAAAABAQAAAAABAAAAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAAAAAQAAAAAAAAAAAAAAA" ~
    "AAAAJGVkdHMAAAAcZWxzdAAAAAAAAAABAAAACgAABAAAAQAAAAABpW1kaWEAAAAgbWRoZAAAAAAA" ~
    "AAAAAAAAAAAAH0AAAARQVcQAAAAAAC1oZGxyAAAAAAAAAABzb3VuAAAAAAAAAAAAAAAAU291bmRI" ~
    "YW5kbGVyAAAAAVBtaW5mAAAAEHNtaGQAAAAAAAAAAAAAACRkaW5mAAAAHGRyZWYAAAAAAAAAAQAA" ~
    "AAx1cmwgAAAAAQAAARRzdGJsAAAAanN0c2QAAAAAAAAAAQAAAFptcDRhAAAAAAAAAAEAAAAAAAAA" ~
    "AAABABAAAAAAH0AAAAAAADZlc2RzAAAAAAOAgIAlAAEABICAgBdAFQAAAAAAu4AAAAWpBYCAgAUV" ~
    "iFblAAaAgIABAgAAACBzdHRzAAAAAAAAAAIAAAABAAAEAAAAAAEAAABQAAAAHHN0c2MAAAAAAAAA" ~
    "AQAAAAEAAAACAAAAAQAAABxzdHN6AAAAAAAAAAAAAAACAAAAFQAAAAQAAAAUc3RjbwAAAAAAAAAB" ~
    "AAAALAAAABpzZ3BkAQAAAHJvbGwAAAACAAAAAf//AAAAHHNiZ3AAAAAAcm9sbAAAAAEAAAACAAAA" ~
    "AQAAAGF1ZHRhAAAAWW1ldGEAAAAAAAAAIWhkbHIAAAAAAAAAAG1kaXJhcHBsAAAAAAAAAAAAAAAA" ~
    "LGlsc3QAAAAkqXRvbwAAABxkYXRhAAAAAQAAAABMYXZmNjEuNy4xMDM=";

  enum wavPackB64 =
    "d3ZwaywAAAAQBAAAUAAAAAAAAABQAAAABBiAAL8rhmMCAAMABAAFAwAAAAAAAIoBAAB/EEFQRVRB" ~
    "R0VY0AcAADwAAAABAAAAAAAAoAAAAAAAAAAADAAAAAAAAABlbmNvZGVyAExhdmY2MS43LjEwM0FQ" ~
    "RVRBR0VY0AcAADwAAAABAAAAAAAAgAAAAAAAAAAA";

  enum aiffId3B64 =
    "Rk9STQAAAQJBSUZGQ09NTQAAABIAAQAAAFAAEEAL+gAAAAAAAABTU05EAAAAqAAAAAAAAAAAAAAA" ~
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA" ~
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA" ~
    "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAElEMyAAAAAsSUQzBAAA" ~
    "AAAAIlRTU0UAAAAOAAADTGF2ZjYxLjcuMTAzAAAAAAAAAAAAAAA=";

  // An ID3v1 tag with a title
  ubyte[] id3v1Tag()
  {
    auto tag = new ubyte[128];
    tag[0 .. 3] = cast(ubyte[])"TAG";
    tag[3 .. 8] = cast(ubyte[])"Title";
    tag[127] = 255; // No genre
    return tag;
  }

  // Run a test with a temporary directory
  void withTempDir(string name, void delegate(string dir) test)
  {
    auto dir = buildPath(tempDir, "taglib-d-" ~ name ~ "-" ~ thisProcessID.to!string);
    mkdirRecurse(dir);
    scope(exit) rmdirRecurse(dir);
    test(dir);
  }

  // Remove the ID3v1 tag from the end of a file, if it has one
  void stripId3v1(string path)
  {
    auto data = cast(ubyte[]) read(path);

    if (data.length >= 128 && data[$ - 128 .. $ - 125] == cast(ubyte[])"TAG")
      write(path, data[0 .. $ - 128]);
  }

  // Write a file and open it
  TagFile openFile(string dir, string name, const(ubyte)[] data)
  {
    auto path = buildPath(dir, name);
    write(path, data);
    return new TagFile(path);
  }

  unittest // File types and tag types of MP3 files
  {
    withTempDir("file-type-mp3", (dir) {
      // No tag
      auto f = openFile(dir, "none.mp3", mp3Data);
      assert(f.isValid);
      assert(f.fileType == FileType.MPEG);
      assert(f.tagTypes == TagTypes.None);

      // ID3v2.4
      f.setProp("TITLE", "Title");
      assert(f.save(TagFileId3Ver.V4));
      f.close;
      stripId3v1(buildPath(dir, "none.mp3")); // TagLib also writes an ID3v1 tag when saving
      f = new TagFile(buildPath(dir, "none.mp3"));
      assert(f.fileType == FileType.MPEG && f.tagTypes == TagTypes.Id3v2 && f.id3Version == 4);
      f.close;

      // Closed files report an unknown type and no tags, like id3Version() reports 0
      assert(cast(int) f.fileType == -1 && f.tagTypes == TagTypes.None && f.id3Version == 0);

      // ID3v2.3
      f = openFile(dir, "v23.mp3", mp3Data);
      f.setProp("TITLE", "Title");
      assert(f.save(TagFileId3Ver.V3));
      f.close;
      stripId3v1(buildPath(dir, "v23.mp3"));
      f = new TagFile(buildPath(dir, "v23.mp3"));
      assert(f.tagTypes == TagTypes.Id3v2 && f.id3Version == 3);
      f.close;

      // ID3v1 only
      f = openFile(dir, "v1.mp3", mp3Data ~ id3v1Tag);
      assert(f.isValid);
      assert(f.fileType == FileType.MPEG && f.tagTypes == TagTypes.Id3v1);
      f.close;

      // ID3v1 and ID3v2
      f = openFile(dir, "both.mp3", mp3Data);
      f.setProp("TITLE", "Title");
      assert(f.save);
      f.close;
      append(buildPath(dir, "both.mp3"), id3v1Tag);
      f = new TagFile(buildPath(dir, "both.mp3"));
      assert(f.tagTypes == (TagTypes.Id3v1 | TagTypes.Id3v2));
      assert(f.tagTypes & TagTypes.Id3v1 && f.tagTypes & TagTypes.Id3v2 && !(f.tagTypes & TagTypes.Ape));
      f.close;
    });
  }

  unittest // File types and tag types of other formats
  {
    withTempDir("file-type-other", (dir) {
      auto f = openFile(dir, "a.flac", Base64.decode(flacB64));
      assert(f.isValid && f.fileType == FileType.FLAC && f.tagTypes == TagTypes.XiphComment);
      f.close;

      f = openFile(dir, "b.flac", Base64.decode(flacNoCommentB64));
      assert(f.isValid && f.fileType == FileType.FLAC && f.tagTypes == TagTypes.None); // FLAC without a comment block
      f.close;

      f = openFile(dir, "a.ogg", Base64.decode(vorbisB64));
      assert(f.isValid && f.fileType == FileType.OggVorbis && f.tagTypes == TagTypes.XiphComment);
      f.close;

      f = openFile(dir, "a.opus", Base64.decode(opusB64));
      assert(f.isValid && f.fileType == FileType.Opus && f.tagTypes == TagTypes.XiphComment);
      f.close;

      f = openFile(dir, "a.oga", Base64.decode(oggFlacB64));
      assert(f.isValid && f.fileType == FileType.OggFlac && f.tagTypes == TagTypes.XiphComment);
      f.close;

      f = openFile(dir, "a.m4a", Base64.decode(m4aB64));
      assert(f.isValid && f.fileType == FileType.MP4 && f.tagTypes == TagTypes.Mp4);
      f.close;

      f = openFile(dir, "a.wv", Base64.decode(wavPackB64));
      assert(f.isValid && f.fileType == FileType.WavPack && f.tagTypes == TagTypes.Ape);
      f.close;

      f = openFile(dir, "a.aiff", Base64.decode(aiffId3B64));
      assert(f.isValid && f.fileType == FileType.AIFF && f.tagTypes == TagTypes.Id3v2);
      f.close;

      // Files without tags
      f = openFile(dir, "b.aiff", aiffData);
      assert(f.isValid && f.fileType == FileType.AIFF && f.tagTypes == TagTypes.None);
      f.close;

      f = openFile(dir, "b.wav", wavData);
      assert(f.isValid && f.fileType == FileType.WAV && f.tagTypes == TagTypes.None);
      f.setProp("TITLE", "Title");
      assert(f.save);
      f.close;
      f = new TagFile(buildPath(dir, "b.wav"));
      assert(f.tagTypes & TagTypes.Id3v2);
      f.close;
    });
  }

  unittest // Files in memory, invalid files and missing files
  {
    auto f = new TagFile(mp3Data);
    assert(f.isValid && f.fileType == FileType.MPEG && f.tagTypes == TagTypes.None);
    f.close;

    f = new TagFile(cast(ubyte[])[1, 2, 3, 4, 5, 6, 7, 8]);
    assert(!f.isValid && cast(int) f.fileType == -1 && f.tagTypes == TagTypes.None);
    f.close;

    withTempDir("file-type-missing", (dir) {
      f = new TagFile(buildPath(dir, "missing.mp3"));
      assert(!f.isValid && cast(int) f.fileType == -1 && f.tagTypes == TagTypes.None);
      f.close;
    });
  }
}
