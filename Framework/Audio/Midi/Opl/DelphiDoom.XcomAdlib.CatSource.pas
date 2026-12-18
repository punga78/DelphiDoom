{******************************************************************************}
{                                                                              }
{  DelphiDoom: X-COM Adlib player - the songs of an ADLIB.CAT or GM.CAT         }
{                                                                              }
{  Derived from OpenXcom (the OpenXcom Developers), GPL v3 or later: see        }
{  Framework\Audio\Midi\Opl\README.md for the license                           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomAdlib.CatSource;

interface

uses
  System.SysUtils, DelphiDoom.Bytes.Archive.Intf, DelphiDoom.XcomAdlib.Intf;

type
  /// <summary>The songs of an Adlib container: the entries of a CAT file, each with the name skipped</summary>
  TXcomCatAdlibSource = class(TInterfacedObject, IXcomAdlibMusicSource)
  strict private
    FArchive: ICatArchive;
  public
    /// <summary>AArchive is the CAT file that holds the songs; it is used by the other methods</summary>
    constructor Create(const AArchive: ICatArchive);
    /// <summary>The number of entries of the CAT file</summary>
    function TrackCount: Integer;
    /// <summary>Loads an entry of the CAT file without its name</summary>
    function LoadTrack(AIndex: Integer): TBytes;
    /// <summary>Loads an entry of the CAT file keeping its name, as the player expects it</summary>
    function LoadTrackWithName(AIndex: Integer): TBytes;
  end;

implementation

{ TXcomCatAdlibSource }

constructor TXcomCatAdlibSource.Create(const AArchive: ICatArchive);
begin
  inherited Create;
  FArchive := AArchive;
end;

function TXcomCatAdlibSource.TrackCount: Integer;
begin
  Result := FArchive.GetCount;
end;

function TXcomCatAdlibSource.LoadTrack(AIndex: Integer): TBytes;
begin
  Result := FArchive.Load(AIndex, False);
end;

function TXcomCatAdlibSource.LoadTrackWithName(AIndex: Integer): TBytes;
begin
  Result := FArchive.Load(AIndex, True);
end;

end.
