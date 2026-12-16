// Small C++ shim giving the TagLib C API access to features of the C++ API which the C API does not expose.
//
// The C API (tag_c.h) always saves ID3v2.4, can't report which version a file uses, and can't report the file type
// or which tag types a file contains. These functions work on the
// same TagLib_File handle which taglib_file_new() returns, so they can be used as a drop in replacement for
// taglib_file_save().

#include <taglib/aifffile.h>
#include <taglib/apefile.h>
#include <taglib/asffile.h>
#include <taglib/flacfile.h>
#include <taglib/itfile.h>
#include <taglib/modfile.h>
#include <taglib/mp4file.h>
#include <taglib/mpcfile.h>
#include <taglib/oggflacfile.h>
#include <taglib/opusfile.h>
#include <taglib/s3mfile.h>
#include <taglib/speexfile.h>
#include <taglib/trueaudiofile.h>
#include <taglib/vorbisfile.h>
#include <taglib/wavpackfile.h>
#include <taglib/xmfile.h>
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

// Tag type bits returned by taglib_file_tag_types(), they must match the TagTypes enum in tag_file.d
enum {
  TagTypeId3v1 = 1 << 0,
  TagTypeId3v2 = 1 << 1,
  TagTypeApe = 1 << 2,
  TagTypeXiphComment = 1 << 3,
  TagTypeMp4 = 1 << 4,
  TagTypeAsf = 1 << 5,
  TagTypeInfo = 1 << 6,
  TagTypeDsdiffDiin = 1 << 7,
  TagTypeMod = 1 << 8,
};

// Is a tag pointer non-null and not empty?
bool hasContent(const Tag *tag)
{
  return tag && !tag->isEmpty();
}

} // namespace

// C++ exceptions must not cross into D, so every function catches everything and reports failure instead.
extern "C" {

// Get the major version (2, 3, or 4) of the ID3v2 tag stored in a file, or 0 if it has none (or the format has no ID3v2).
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


// Get the type of a file. The C API (tag_c.h) can't report it. Returns the TagLib_File_Type of the file, or -1 if the
// file is invalid or its type is not known. -1 is not one of the TagLib_File_Type values.
int taglib_file_type(const TagLib_File *file)
{
  try {
    auto *ref = reinterpret_cast<const FileRef *>(file);
    if (!ref || ref->isNull() || !ref->file())
      return -1;

    const File *f = ref->file();

    // The Ogg subclasses are checked individually, none of them derives from another
    if (dynamic_cast<const MPEG::File *>(f))
      return TagLib_File_MPEG;
    if (dynamic_cast<const Ogg::Vorbis::File *>(f))
      return TagLib_File_OggVorbis;
    if (dynamic_cast<const Ogg::Opus::File *>(f))
      return TagLib_File_Opus;
    if (dynamic_cast<const Ogg::Speex::File *>(f))
      return TagLib_File_Speex;
    if (dynamic_cast<const Ogg::FLAC::File *>(f))
      return TagLib_File_OggFlac;
    if (dynamic_cast<const FLAC::File *>(f))
      return TagLib_File_FLAC;
    if (dynamic_cast<const MPC::File *>(f))
      return TagLib_File_MPC;
    if (dynamic_cast<const WavPack::File *>(f))
      return TagLib_File_WavPack;
    if (dynamic_cast<const TrueAudio::File *>(f))
      return TagLib_File_TrueAudio;
    if (dynamic_cast<const MP4::File *>(f))
      return TagLib_File_MP4;
    if (dynamic_cast<const ASF::File *>(f))
      return TagLib_File_ASF;
    if (dynamic_cast<const RIFF::AIFF::File *>(f))
      return TagLib_File_AIFF;
    if (dynamic_cast<const RIFF::WAV::File *>(f))
      return TagLib_File_WAV;
    if (dynamic_cast<const APE::File *>(f))
      return TagLib_File_APE;
    // IT, S3M and XM are in their own namespaces, the module formats all derive from Mod::FileBase
    if (dynamic_cast<const IT::File *>(f))
      return TagLib_File_IT;
    if (dynamic_cast<const S3M::File *>(f))
      return TagLib_File_S3M;
    if (dynamic_cast<const XM::File *>(f))
      return TagLib_File_XM;
    if (dynamic_cast<const Mod::File *>(f))
      return TagLib_File_Mod;
    if (dynamic_cast<const DSF::File *>(f))
      return TagLib_File_DSF;
    if (dynamic_cast<const DSDIFF::File *>(f))
      return TagLib_File_DSDIFF;

    return -1;
  } catch (...) {
    return -1;
  }
}

// Get the types of the tags stored in a file, as a combination of TagTypeBits values. Tags which are always present in
// a format (MP4, ASF, Ogg Xiph comments) are only reported when they are not empty. Returns 0 if the file has no tags or
// is invalid. This reports what is stored in the file, so call it before changing tags if the stored state matters.
unsigned int taglib_file_tag_types(const TagLib_File *file)
{
  try {
    auto *ref = reinterpret_cast<const FileRef *>(file);
    if (!ref || ref->isNull() || !ref->file())
      return 0;

    File *f = ref->file();
    unsigned int types = 0;

    if (auto *mpeg = dynamic_cast<MPEG::File *>(f)) {
      if (mpeg->hasID3v1Tag()) types |= TagTypeId3v1;
      if (mpeg->hasID3v2Tag()) types |= TagTypeId3v2;
      if (mpeg->hasAPETag()) types |= TagTypeApe;
    } else if (auto *flac = dynamic_cast<FLAC::File *>(f)) {
      if (flac->hasID3v1Tag()) types |= TagTypeId3v1;
      if (flac->hasID3v2Tag()) types |= TagTypeId3v2;
      if (flac->hasXiphComment()) types |= TagTypeXiphComment;
    } else if (auto *oggFlac = dynamic_cast<Ogg::FLAC::File *>(f)) {
      if (oggFlac->hasXiphComment()) types |= TagTypeXiphComment;
    } else if (dynamic_cast<Ogg::File *>(f)) { // Vorbis, Opus, Speex
      if (hasContent(f->tag())) types |= TagTypeXiphComment;
    } else if (auto *mpc = dynamic_cast<MPC::File *>(f)) {
      if (mpc->hasID3v1Tag()) types |= TagTypeId3v1;
      if (mpc->hasAPETag()) types |= TagTypeApe;
    } else if (auto *wv = dynamic_cast<WavPack::File *>(f)) {
      if (wv->hasID3v1Tag()) types |= TagTypeId3v1;
      if (wv->hasAPETag()) types |= TagTypeApe;
    } else if (auto *ape = dynamic_cast<APE::File *>(f)) {
      if (ape->hasID3v1Tag()) types |= TagTypeId3v1;
      if (ape->hasAPETag()) types |= TagTypeApe;
    } else if (auto *tta = dynamic_cast<TrueAudio::File *>(f)) {
      if (tta->hasID3v1Tag()) types |= TagTypeId3v1;
      if (tta->hasID3v2Tag()) types |= TagTypeId3v2;
    } else if (auto *wav = dynamic_cast<RIFF::WAV::File *>(f)) {
      if (wav->hasID3v2Tag()) types |= TagTypeId3v2;
      if (wav->hasInfoTag()) types |= TagTypeInfo;
    } else if (auto *aiff = dynamic_cast<RIFF::AIFF::File *>(f)) {
      if (aiff->hasID3v2Tag()) types |= TagTypeId3v2;
    } else if (auto *dsf = dynamic_cast<DSF::File *>(f)) {
      if (hasContent(dsf->tag())) types |= TagTypeId3v2;
    } else if (auto *dsdiff = dynamic_cast<DSDIFF::File *>(f)) {
      if (dsdiff->hasID3v2Tag()) types |= TagTypeId3v2;
      if (dsdiff->hasDIINTag()) types |= TagTypeDsdiffDiin;
    } else if (dynamic_cast<MP4::File *>(f)) {
      if (hasContent(f->tag())) types |= TagTypeMp4;
    } else if (dynamic_cast<ASF::File *>(f)) {
      if (hasContent(f->tag())) types |= TagTypeAsf;
    } else if (dynamic_cast<Mod::FileBase *>(f)) {
      if (hasContent(f->tag())) types |= TagTypeMod;
    }

    return types;
  } catch (...) {
    return 0;
  }
}

} // extern "C"
