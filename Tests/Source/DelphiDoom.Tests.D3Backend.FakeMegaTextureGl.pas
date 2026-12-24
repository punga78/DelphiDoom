{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the GL calls of the mega textures }
{  as lines                                                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeMegaTextureGl;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.D3Backend.MegaTexture.Types,
  DelphiDoom.D3Backend.MegaTextureGl.Intf;

type
  /// <summary>
  ///   ID3MegaTextureGl that writes a line for every call, the lines of harness_megatexture.cpp: "select n",
  ///   "bindnull", "vplocal i p0 p1 p2 p3" (bits of the floats) and "texsub level x y size fnv" (FNV-1a 32 of the
  ///   size x size x 4 bytes)
  /// </summary>
  TTestD3FakeMegaTextureGl = class(TInterfacedObject, ID3MegaTextureGl)
  strict private
    FLines: TStrings;
  public
    /// <summary>The lines go to ALines (not owned)</summary>
    constructor Create(const ALines: TStrings);
    /// <summary>The 8 hexadecimal digits of the bits of a float</summary>
    class function FloatBits(const AValue: Single): string; static;
    /// <summary>FNV-1a 32 of a block, as 8 hexadecimal digits</summary>
    class function Fnv32(const AData: Pointer; const ASize: Integer): string; static;
    /// <summary>"select n"</summary>
    procedure SelectTexture(const AUnit: Integer);
    /// <summary>"bindnull"</summary>
    procedure BindNull;
    /// <summary>"vplocal i ..."</summary>
    procedure VertexProgramLocalParameter(const AIndex: Integer; const AParameters: TD3MegaTextureParms);
    /// <summary>"texsub level x y size fnv"</summary>
    procedure TexSubImage2D(const ALevel, AX, AY, ASize: Integer; const APixels: Pointer);
  end;

implementation

uses
  System.SysUtils;

{ TTestD3FakeMegaTextureGl }

constructor TTestD3FakeMegaTextureGl.Create(const ALines: TStrings);
begin
  inherited Create;
  FLines := ALines;
end;

class function TTestD3FakeMegaTextureGl.FloatBits(const AValue: Single): string;
var
  LValue: Single;
begin
  LValue := AValue;
  Result := LowerCase(IntToHex(PCardinal(@LValue)^, 8));
end;

class function TTestD3FakeMegaTextureGl.Fnv32(const AData: Pointer; const ASize: Integer): string;
var
  LHash: Cardinal;
  LByte: PByte;
  LIndex: Integer;
begin
  LHash := 2166136261;
  LByte := AData;
  for LIndex := 0 to ASize - 1 do
  begin
    LHash := LHash xor LByte^;
    LHash := Cardinal(UInt64(LHash) * 16777619);
    Inc(LByte);
  end;
  Result := LowerCase(IntToHex(LHash, 8));
end;

procedure TTestD3FakeMegaTextureGl.SelectTexture(const AUnit: Integer);
begin
  FLines.Add(Format('select %d', [AUnit]));
end;

procedure TTestD3FakeMegaTextureGl.BindNull;
begin
  FLines.Add('bindnull');
end;

procedure TTestD3FakeMegaTextureGl.VertexProgramLocalParameter(const AIndex: Integer;
  const AParameters: TD3MegaTextureParms);
begin
  FLines.Add(Format('vplocal %d %s %s %s %s', [AIndex, FloatBits(AParameters[0]), FloatBits(AParameters[1]),
    FloatBits(AParameters[2]), FloatBits(AParameters[3])]));
end;

procedure TTestD3FakeMegaTextureGl.TexSubImage2D(const ALevel, AX, AY, ASize: Integer; const APixels: Pointer);
begin
  FLines.Add(Format('texsub %d %d %d %d %s', [ALevel, AX, AY, ASize, Fnv32(APixels, ASize * ASize * 4)]));
end;

end.
