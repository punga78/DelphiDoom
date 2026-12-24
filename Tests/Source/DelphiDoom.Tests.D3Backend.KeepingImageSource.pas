{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the image files that were read    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.KeepingImageSource;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Texture.IdImage.Intf;

type
  /// <summary>
  ///   IIdImageSource in front of another one: every file read is also written under a folder (its relative path),
  ///   so that the harness of the C++ reads the same bytes; without a folder it only counts
  /// </summary>
  TTestD3BackendKeepingImageSource = class(TInterfacedObject, IIdImageSource)
  strict private
    FInner: IIdImageSource;
    FFolder: string;
    FRead: Integer;
    FMissing: Integer;
  public
    /// <summary>In front of AInner, writing under AFolder ('' writes nothing)</summary>
    constructor Create(const AInner: IIdImageSource; const AFolder: string);
    /// <summary>The file of AInner, kept</summary>
    function ReadFile(const AName: string; out ABytes: TBytes; out ATimestamp: Int64): Boolean;
    /// <summary>The files read</summary>
    property Read: Integer read FRead;
    /// <summary>The files asked that were not there</summary>
    property Missing: Integer read FMissing;
  end;

implementation

uses
  System.IOUtils;

{ TTestD3BackendKeepingImageSource }

constructor TTestD3BackendKeepingImageSource.Create(const AInner: IIdImageSource; const AFolder: string);
begin
  inherited Create;
  FInner := AInner;
  FFolder := AFolder;
end;

function TTestD3BackendKeepingImageSource.ReadFile(const AName: string; out ABytes: TBytes;
  out ATimestamp: Int64): Boolean;
var
  LPath: string;
begin
  Result := FInner.ReadFile(AName, ABytes, ATimestamp);
  if not Result then
  begin
    Inc(FMissing);
    Exit;
  end;
  Inc(FRead);
  if FFolder = '' then
    Exit;
  LPath := TPath.Combine(FFolder, AName.Replace('/', '\'));
  ForceDirectories(ExtractFileDir(LPath));
  TFile.WriteAllBytes(LPath, ABytes);
end;

end.
