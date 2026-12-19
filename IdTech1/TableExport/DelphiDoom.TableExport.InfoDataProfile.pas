{******************************************************************************}
{                                                                              }
{  DelphiDoom: TableExport library - the shape of the generated tables (types)         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.TableExport.InfoDataProfile;

{$I DelphiDoom.TableExport.inc}

interface

uses
  DelphiDoom.TableExport.Types, DelphiDoom.TableExport.Profile;

type
  /// <summary>How a field of the record of a sound or of a song is written</summary>
  TExportInfoDataKind = (
    /// <summary>A text: Index is a TExportSoundText or a TExportMusicText</summary>
    idText,
    /// <summary>A number: Index is a TExportSoundField</summary>
    idNumber,
    /// <summary>"true" or "false" of a number: Index is a TExportSoundField</summary>
    idBoolean,
    /// <summary>The link of a sound as the address of the sound it links to (nil if none)</summary>
    idLink,
    /// <summary>A value that every record has: Fixed is the text of the value</summary>
    idFixed);

  /// <summary>One field of the record of a sound or of a song</summary>
  TExportInfoDataLine = record
    /// <summary>The name of the field in the Pascal record</summary>
    Name: string;
    Kind: TExportInfoDataKind;
    Index: Integer;
    Fixed: string;
  end;

  /// <summary>
  ///   What each game has in the records of its tables that the model of the tables does not say: the
  ///   fields of sfxinfo_t and musicinfo_t, the fields of mobjinfo_t that are unsigned. Data, not conditions
  /// </summary>
  // stile-ok: S05 i due tipi di dati sono la forma dello stesso profilo (come Profile.pas)
  TExportInfoDataProfile = record
    Game: TExportGame;
    /// <summary>The fields of sfxinfo_t that the table gives, in the order of the record</summary>
    SoundLines: TArray<TExportInfoDataLine>;
    /// <summary>The fields of musicinfo_t that the table gives, in the order of the record</summary>
    MusicLines: TArray<TExportInfoDataLine>;
    /// <summary>The fields of mobjinfo_t of an unsigned type (the model keeps their bits in an Integer)</summary>
    UnsignedFields: TArray<string>;
  end;

implementation

end.
