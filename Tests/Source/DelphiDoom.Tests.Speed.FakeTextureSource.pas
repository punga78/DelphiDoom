{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the speed library - the textures of the data folder    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.FakeTextureSource;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.SysUtils, System.Generics.Collections,
  DelphiDoom.Speed.Intf;

type
  /// <summary>Every texture is a picture of 4 x 4 pixels of one color; the names asked are kept</summary>
  TFakeSpeedTextureSource = class(TInterfacedObject, ISpeedTextureSource)
  strict private
    FNames: TList<string>;
  public
    /// <summary>No name asked yet</summary>
    constructor Create;
    /// <summary>Frees the names</summary>
    destructor Destroy; override;
    /// <summary>A yellow picture of 4 x 4 pixels for every name; the name is kept in Names</summary>
    function TryLoad(const AFileName: string; out AWidth, AHeight: Integer; out ARgba: TBytes): Boolean;
    /// <summary>The names of the files asked, in order</summary>
    property Names: TList<string> read FNames;
  end;

implementation

const
  PICTURE_SIZE = 4;

constructor TFakeSpeedTextureSource.Create;
begin
  inherited Create;
  FNames := TList<string>.Create;
end;

destructor TFakeSpeedTextureSource.Destroy;
begin
  FNames.Free;
  inherited Destroy;
end;

function TFakeSpeedTextureSource.TryLoad(const AFileName: string; out AWidth, AHeight: Integer;
  out ARgba: TBytes): Boolean;
var
  LIndex: Integer;
begin
  FNames.Add(AFileName);
  AWidth := PICTURE_SIZE;
  AHeight := PICTURE_SIZE;
  SetLength(ARgba, AWidth * AHeight * 4);
  for LIndex := 0 to AWidth * AHeight - 1 do
  begin
    ARgba[LIndex * 4] := 200;
    ARgba[LIndex * 4 + 1] := 200;
    ARgba[LIndex * 4 + 2] := 55;
    ARgba[LIndex * 4 + 3] := 255;
  end;
  Result := True;
end;

end.
