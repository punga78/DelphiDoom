{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom surface library - the contracts of the HD pack of sprites  }
{  (issue 217): where the files are, how a file becomes a picture, the        }
{  catalog that answers for a sprite of a set                                  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomSurface.Hd.Intf;

{$I DelphiDoom.XcomSurface.inc}

interface

uses
  System.SysUtils, DelphiDoom.XcomSurface.HdImage;

type
  /// <summary>Hears a warning about the pack (the log of the program)</summary>
  TXcomHdWarning = reference to procedure(const AText: string);

  /// <summary>
  ///   Turns the bytes of a file of the pack into the picture of a sprite at the scale asked for. One for each kind
  ///   of file (PNG, SVG)
  /// </summary>
  // stile-ok: S05 contract unit: the small interfaces of the HD pack live together
  IXcomHdDecoder = interface
    ['{9C1F2A70-217A-4E31-9B0D-217000000001}']
    /// <summary>
    ///   The picture of a sprite of ASpriteWidth x ASpriteHeight pixels of the game, AScale pixels of the screen for
    ///   each: APixels holds ASpriteWidth x AScale by ASpriteHeight x AScale pixels $AARRGGBB, rows from the top.
    ///   False, with the reason, when the file is not one the decoder can read or does not fit the sprite. True with a
    ///   reason: the picture is used, and the reason is a warning about it (something of the file is not drawn)
    /// </summary>
    function Decode(const AData: TBytes; ASpriteWidth, ASpriteHeight, AScale: Integer;
      out APixels: TArray<Cardinal>; out AReason: string): Boolean;
  end;

  /// <summary>
  ///   The files of the pack: a folder for every set (its name as the game knows it, 'BLANKS.PCK', 'AVENGER'), a
  ///   file for every sprite named by its index ('7.png', '7.svg')
  /// </summary>
  // stile-ok: S05 contract unit: the small interfaces of the HD pack live together
  IXcomHdFiles = interface
    ['{9C1F2A70-217A-4E31-9B0D-217000000002}']
    /// <summary>The names of the sets that have a folder</summary>
    function SetNames: TArray<string>;
    /// <summary>The indexes of the sprites of a set that have a file, in increasing order</summary>
    function Indexes(const ASetName: string): TArray<Integer>;
    /// <summary>The bytes of the file of a sprite and its extension in lower case without the dot; false if none</summary>
    function TryRead(const ASetName: string; AIndex: Integer; out AExtension: string; out AData: TBytes): Boolean;
  end;

  /// <summary>
  ///   The pack as the drawing sees it: the picture of a sprite of a set at a scale, made the first time it is asked
  ///   for and kept until the scale changes. A sprite without a file, or whose file cannot be read, has none: the
  ///   original sprite stays
  /// </summary>
  // stile-ok: S05 contract unit: the small interfaces of the HD pack live together
  IXcomHdCatalog = interface
    ['{9C1F2A70-217A-4E31-9B0D-217000000003}']
    /// <summary>The names of the sets the pack has</summary>
    function SetNames: TArray<string>;
    /// <summary>The indexes of the sprites of a set the pack has</summary>
    function Indexes(const ASetName: string): TArray<Integer>;
    /// <summary>
    ///   The picture of a sprite at a scale, or nil. It belongs to the catalog and lives until a picture at another
    ///   scale is asked for
    /// </summary>
    function Find(const ASetName: string; AIndex, ASpriteWidth, ASpriteHeight, AScale: Integer): TXcomHdImage;
    /// <summary>Why the files that could not be used were not (one line each, for the log)</summary>
    function Warnings: TArray<string>;
    /// <summary>Adds a warning about the pack (who reads it finds a sprite the game does not have, for example)</summary>
    procedure Warn(const AText: string);
  end;

implementation

end.
