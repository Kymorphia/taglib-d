# TagLib D binding

**taglib-d** is a [D language](https://www.dlang.org) binding to the popular [TagLib Audio Meta-Data Library](https://taglib.org/).
This project uses the "simple" C API which is a general purpose interface to all TagLib supported file types.

## Version

Currently taglib-d works with TagLib version 2.x (2.0.2 as of this writing).
This is a relatively new major version and is available on more recent releases of Linux distributions such as Ubuntu 25.04.

The version of taglib-d will match major versions of the TagLib library,
but the minor and micro versions will have no relation between the projects.

## API Documentation

The generated [API Reference Documentation](https://www.kymorphia.com/taglib-d) provides complete documentation on the D and C APIs.
What follows is an overview and some code examples which can be used to get started quickly on developing with TagLib.

## Modules

* [taglib](https://www.kymorphia.com/taglib-d/) is the main top-level package module which includes the other relevant modules.
* `taglib.tag_file` contains the [TagFile](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.html)
  class that is used for interfacing with files and their metadata tags.
* `taglib.tag_variant` implements the [TagVariant](https://www.kymorphia.com/taglib-d/taglib.tag_variant.TagVariant.html)
  structure which wraps the underlying C variant type used for different tag value types.
* [taglib.tag_c](https://www.kymorphia.com/taglib-d/taglib.tag_c.html) is the raw C API which the D object-oriented API is built on.
  This is not imported in the main `taglib` module and likely wont be used by most users,
  as the D API offers all functionality but with a more convenient native D API.

## TagFile

There are 3 ways to create a [TagFile](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.html) object.

* From a [filename](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.this.1.html) where TagLib tries to guess the file type.
* Using a [filename and type](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.this.2.html) to specify what the file type is.
* From a [buffer in memory](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.this.3.html).

### Basic Properties

Once a TagFile has been created and references a valid supported media file with tags,
[isValid](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.isValid.html) is true,
there are a number of D properties which can be read.

This includes media tags such as:
[title](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.title.1.html),
[artist](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.artist.1.html),
[album](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.album.1.html),
[comment](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.comment.1.html),
[genre](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.genre.1.html),
[year](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.year.1.html), and
[track](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.track.1.html).

These properties also have corresponding setters for assigning values for saving tags (a null string is the same
as an empty one).

Additionally there are these read-only audio properties:
[length](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.length.html),
[bitRate](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.bitRate.html),
[sampleRate](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.sampleRate.html),
and [channels](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.channels.html).

### Named Properties

TagLib also provides a general purpose API to access properties as text key/value pairs.
This includes the [Basic Properties](#basic-properties) as described in the previous section,
as well as additional defined properties, or even custom properties.
These are provided through the following API methods:

* [TagFile.propValues](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.propValues.html)
  returns an associative array of all text properties offered in a file format independent way.
  Keys are uppercase and can have underscores. All map values are dynamic arrays of unicode strings.
  Most values consist of a single string value, but the API makes it possible to have multiple values.
* [TagFile.prop](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.prop.html)
  can be used to get the value of a single known property by its key.
  Property values are dynamic arrays of strings, usually just one string value.
* [TagFile.propKeys](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.propKeys.html)
  returns a list of all the property keys defined for the TagFile.

For setting named properties the following methods can be used:

* [TagFile.setProp](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.setProp.html)
  can be used to set a single value of a property or clear it (if null is passed as the value).
* [TagFile.setPropValues](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.setPropValues.html)
  sets a property to several values at once, or clears it (if an empty array is passed).
* [TagFile.appendProp](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.appendProp.html)
  appends a value to the existing values of a named property or clears it (if null is passed as the value).

For more information on key names for named properties, please consult the
[TagLib::PropertyMap Class C++ Reference](https://taglib.org/api/classTagLib_1_1PropertyMap.html).

### Complex Properties

In addition to [Basic Properties](#basic-properties) and [Named Properties](#named-properties),
TagLib also offers an interface for properties with more complex value types.

Complex properties use the [TagVariant](https://www.kymorphia.com/taglib-d/taglib.tag_variant.TagVariant.html)
structure to store different values types, described in more detail in the next section.
A complex property can have several entries (a file can have several pictures, for example).
Each entry is a `ComplexEntry`, an associative array of attribute names to TagVariant values.

These are the methods which can be used for getting complex properties:

* [TagFile.complexPropValues](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.complexPropValues.html)
  can be used to get all complex properties. It returns an associative array,
  with the key being the complex property name and the value being an array of `ComplexEntry`.
* [TagFile.complexProp](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.complexProp.html)
  can be used to get the entries of a single complex property, which are returned as an array of `ComplexEntry`.
* [TagFile.complexPropKeys](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.complexPropKeys.html)
  returns a dynamic array of all the complex property key names which have values in the TagFile.

The related setter methods for complex properties are described below:

* [TagFile.setComplexProp](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.setComplexProp.html)
  replaces all the entries of a complex property with an array of `ComplexEntry` (an empty array clears it).
* [TagFile.appendComplexProp](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.appendComplexProp.html)
  adds one `ComplexEntry` to a complex property.
* [TagFile.clearComplexProp](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.clearComplexProp.html)
  removes all the entries of a complex property.

#### TagVariant

taglib-d uses the [TagVariant](https://www.kymorphia.com/taglib-d/taglib.tag_variant.TagVariant.html) structure
to provide a container for storing complex property values. Supported types include:
bool, int, uint, long, ulong, double, string, string[], and ubyte[].

`TagVariant` methods and templates:

* A TagVariant can be constructed from a supported D value, using the
  [constructor template](https://www.kymorphia.com/taglib-d/taglib.tag_variant.TagVariant.this.1.html).
* It can also be constructed using a C [TagLib_Variant](https://www.kymorphia.com/taglib-d/taglib.tag_variant.TagVariant.this.2.html)
  type, but this is mostly just used internally. The value is copied.
* The [get](https://www.kymorphia.com/taglib-d/taglib.tag_variant.TagVariant.get.html)
  and [set](https://www.kymorphia.com/taglib-d/taglib.tag_variant.TagVariant.set.html)
  templates can be used to get and set a TagVariant using D types.

A TagVariant owns a copy of its value (arrays are copied when they are set and when they are read), so it is safe to
keep and change the original arrays afterwards.

### Saving

When tags have been changed with TagFile setter methods, the changes can be saved by calling the
[TagFile.save](https://www.kymorphia.com/taglib-d/taglib.tag_file.TagFile.save.html) method.

#### ID3 tag versions

Formats which use ID3v2 tags (MP3, WAV, AIFF, DSF and DSDIFF) are saved with ID3v2.4 tags by default.
To write ID3v2.3 tags, which are understood by a wider range of players and devices, pass a
`TagFileId3Ver` to `TagFile.save`:

```d
tagFile.save(TagFileId3Ver.V3);
```

The `TagFile.id3Version` property returns the version of the ID3v2 tag stored in a file (3 or 4, or 0 if there is
none). Read it before changing any tags to save a file with the same version it was loaded with.
The version is ignored for formats which do not use ID3v2 tags.

ID3v2.3 has some limits compared to ID3v2.4. Multiple values for a field (such as several artists) are stored
separated by a null character and not all players show them, the time of day in a date is not saved, and some
v2.4 only information is dropped.

#### File type and tag types

The `TagFile.fileType` property returns the type of the file (a `FileType` value such as `FileType.MPEG` for MP3
files or `FileType.FLAC` for FLAC files), or `cast(FileType) -1` if the type is not known or the file could not be read.

The `TagFile.tagTypes` property returns the types of the tags stored in the file as a combination of `TagTypes` flags,
for example `TagTypes.Id3v2 | TagTypes.Id3v1` for an MP3 file which has both, or `TagTypes.None` if it has no tags.
Together with `id3Version` this can be used to show which tag format a file uses. Formats whose tag is always present
(MP4, ASF and the Ogg formats) only report it when it is not empty. Read it before changing tags if the stored state
matters.

## Examples

Examples can be found in the [examples directory](examples/).

### Building

taglib-d includes a small C++ shim (for the ID3 version support), so building it needs a C++ compiler and the
TagLib development files (`pkg-config` must be able to find `taglib`). The `g++` compiler is used by default, set the
`CXX` environment variable to use another one. Unit tests can be run with `dub test`.

The shim is currently only built automatically on POSIX systems (Linux, macOS, BSD). On Windows the ID3 version
functions of the shim have to be compiled and linked in separately.

### Dub Config

To use taglib-d just add it to your project dependencies in your dub.json file.
For example:

```json
{
	"name": "My awesome D project using taglib-d",
	"description": "Super awesome",
	"copyright": "Copyright © 2025, D Wizard <wizard@d-rawks.biz>",
	"dependencies": {
    "taglib-d": "~>2.0.0"
	}
}
```

## DTagLib

[DTagLib](https://github.com/jpf91/DTagLib) is another D language binding for TagLib.
However, the last commit on this project was 14 years ago and it hasn't been updated to support the newer API.
It was therefore decided to create taglib-d as a separate project
and also for the purpose of having more creative freedom without concern for backwards compatibility.
