// Small C++ shim giving the TagLib C API access to the ID3v2 version options of the C++ API.
//
// The C API (tag_c.h) always saves ID3v2.4 and can't report which version a file uses. These functions work on the
// same TagLib_File handle which taglib_file_new() returns, so they can be used as a drop in replacement for
// taglib_file_save().

#include <taglib/aifffile.h>
#include <taglib/dsdifffile.h>
#include <taglib/dsffile.h>
#include <taglib/fileref.h>
#include <taglib/id3v2header.h>
#include <taglib/id3v2tag.h>
#include <taglib/mpegfile.h>
#include <taglib/tag_c.h>
#include <taglib/wavfile.h>

using namespace TagLib;

namespace {

// Get the ID3v2 tag of a file which has one stored on disk, nullptr if there isn't one or the format can't have one
ID3v2::Tag *storedId3v2Tag(File *f)
{
  if (auto *mpeg = dynamic_cast<MPEG::File *>(f))
    return mpeg->hasID3v2Tag() ? mpeg->ID3v2Tag(false) : nullptr;
  if (auto *wav = dynamic_cast<RIFF::WAV::File *>(f))
    return wav->hasID3v2Tag() ? wav->ID3v2Tag() : nullptr;
  if (auto *aiff = dynamic_cast<RIFF::AIFF::File *>(f))
    return aiff->hasID3v2Tag() ? aiff->tag() : nullptr;
  if (auto *dsdiff = dynamic_cast<DSDIFF::File *>(f))
    return dsdiff->hasID3v2Tag() ? dsdiff->ID3v2Tag() : nullptr;
  if (auto *dsf = dynamic_cast<DSF::File *>(f)) // DSF has no hasID3v2Tag(), an empty tag means there is none
    return dsf->tag() && !dsf->tag()->isEmpty() ? dsf->tag() : nullptr;
  return nullptr;
}

} // namespace

// C++ exceptions must not cross into D, so every function catches everything and reports failure instead.
extern "C" {

// Get the major version (3 or 4) of the ID3v2 tag stored in a file, or 0 if it has none (or the format has no ID3v2).
// Call this before changing tags, since a tag created in memory is always version 4.
unsigned int taglib_file_id3v2_version(const TagLib_File *file)
{
  try {
    auto *ref = reinterpret_cast<const FileRef *>(file);
    if (!ref || ref->isNull())
      return 0;

    auto *tag = storedId3v2Tag(ref->file());
    return tag && tag->header() ? tag->header()->majorVersion() : 0;
  } catch (...) {
    return 0;
  }
}

// Save a file like taglib_file_save() does (all tag types, removing the others), but with the given ID3v2 version.
// Only 3 (ID3v2.3) and 4 (ID3v2.4) exist, any other value is treated as 4. File types which do not use ID3v2 are saved
// normally and the version is ignored. Returns false on failure.
bool taglib_file_save_id3v2(TagLib_File *file, int version)
{
  try {
    auto *ref = reinterpret_cast<FileRef *>(file);
    if (!ref || ref->isNull())
      return false;

    const auto v = version == 3 ? ID3v2::v3 : ID3v2::v4;
    File *f = ref->file();

    if (auto *mpeg = dynamic_cast<MPEG::File *>(f))
      return mpeg->save(MPEG::File::AllTags, File::StripOthers, v);
    if (auto *wav = dynamic_cast<RIFF::WAV::File *>(f))
      return wav->save(RIFF::WAV::File::AllTags, File::StripOthers, v);
    if (auto *aiff = dynamic_cast<RIFF::AIFF::File *>(f))
      return aiff->save(v);
    if (auto *dsf = dynamic_cast<DSF::File *>(f))
      return dsf->save(v);
    if (auto *dsdiff = dynamic_cast<DSDIFF::File *>(f))
      return dsdiff->save(DSDIFF::File::AllTags, File::StripOthers, v);

    return ref->save();
  } catch (...) {
    return false;
  }
}

} // extern "C"
