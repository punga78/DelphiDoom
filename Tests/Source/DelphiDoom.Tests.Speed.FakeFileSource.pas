{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the speed library - the files of the models, in memory }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.FakeFileSource;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  DelphiDoom.Speed.Intf, DelphiDoom.Speed.FileSource.Intf;

type
  /// <summary>The files of the models: the bytes given to a name, and how many times each name was read</summary>
  TFakeSpeedFileSource = class(TInterfacedObject, ISpeedFileSource)
  strict private
    FFiles: TDictionary<string, TBytes>;
    FReads: TDictionary<string, Integer>;
    FTextures: ISpeedTextureSource;
  public
    /// <summary>No file, no texture</summary>
    constructor Create;
    /// <summary>Frees the files</summary>
    destructor Destroy; override;
    /// <summary>The bytes of a file, in the place of the ones it had (the name is not case sensitive)</summary>
    procedure Add(const AName: string; const ABytes: TBytes);
    /// <summary>How many times TryRead asked for the name</summary>
    function ReadsOf(const AName: string): Integer;
    /// <summary>The bytes given to the name with Add; False, with nil bytes, when there are none</summary>
    function TryRead(const AName: string; out ABytes: TBytes): Boolean;
    /// <summary>TextureSource</summary>
    function Textures: ISpeedTextureSource;
    /// <summary>What Textures gives (nil: the data folder has no texture)</summary>
    property TextureSource: ISpeedTextureSource read FTextures write FTextures;
  end;

implementation

constructor TFakeSpeedFileSource.Create;
begin
  inherited Create;
  FFiles := TDictionary<string, TBytes>.Create;
  FReads := TDictionary<string, Integer>.Create;
end;

destructor TFakeSpeedFileSource.Destroy;
begin
  FReads.Free;
  FFiles.Free;
  inherited Destroy;
end;

procedure TFakeSpeedFileSource.Add(const AName: string; const ABytes: TBytes);
begin
  FFiles.AddOrSetValue(UpperCase(AName), ABytes);
end;

function TFakeSpeedFileSource.ReadsOf(const AName: string): Integer;
begin
  if not FReads.TryGetValue(UpperCase(AName), Result) then
    Result := 0;
end;

function TFakeSpeedFileSource.TryRead(const AName: string; out ABytes: TBytes): Boolean;
begin
  FReads.AddOrSetValue(UpperCase(AName), ReadsOf(AName) + 1);
  Result := FFiles.TryGetValue(UpperCase(AName), ABytes);
  if not Result then
    ABytes := nil;
end;

function TFakeSpeedFileSource.Textures: ISpeedTextureSource;
begin
  Result := FTextures;
end;

end.
