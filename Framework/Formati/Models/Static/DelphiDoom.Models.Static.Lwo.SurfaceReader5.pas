{******************************************************************************}
{                                                                              }
{  DelphiDoom: 3D models library - static models: a surface of an LWOB file    }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software): renderer\Model_lwo.cpp   }
{  (lwGetSurface5, get_texture, add_clip, add_tvel). Copyright (C) 1999-2011   }
{  id Software LLC, a ZeniMax Media company. This unit is derived from the     }
{  Doom 3 GPL source code and is therefore available under the GNU General     }
{  Public License, version 3 or (at your option) any later version, with the   }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Models.Static.Lwo.SurfaceReader5;

{$I DelphiDoom.Models.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils,
  DelphiDoom.Models.Static.Lwo.Types,
  DelphiDoom.Models.Static.Lwo.Channel.Types,
  DelphiDoom.Models.Static.Lwo.ChunkReader;

type
  /// <summary>
  ///   Reads a SURF chunk of an LWOB file (lwGetSurface5). The textures of the old format add clips
  ///   and envelopes to the object, so the object is an argument
  /// </summary>
  TLwoSurfaceReader5 = class
  strict private
    FReader: TLwoChunkReader;
    FSurface: TLwoSurface;
    FTexture: TLwoTexture;
    /// <summary>The channel of the last texture, 0 before the first one</summary>
    FChannel: Cardinal;
    procedure ReadSubChunk(const ASubChunk: TLwoSubChunk; var AObject: TLwoObject);
    function ReadTextureSubChunk(const ASubChunk: TLwoSubChunk; var AObject: TLwoObject): Boolean;
    procedure ReadFlags;
    procedure ReadTextureFlags;
    procedure CommitTexture;
    procedure BeginTexture(AChannel: Cardinal; const ASubChunk: TLwoSubChunk);
    procedure NeedTexture;
    function ReadString(const ASubChunk: TLwoSubChunk): AnsiString;
    class function AddClip(const AName: AnsiString; var AObject: TLwoObject): Integer; static;
    class function AddVelocity(const APosition, AVelocity: array of Single; var AObject: TLwoObject): Integer; static;
  public
    /// <summary>Raises EStaticModelException if the chunk is not valid</summary>
    function Read(const AChunk: TBytes; AOffset: Integer; var AObject: TLwoObject): TLwoSurface;
  end;

implementation

uses
  System.Math,
  System.AnsiStrings;

const
  ID_IMAP = $494D4150;
  ID_PROC = $50524F43;
  ID_ISEQ = $49534551;
  ID_STIL = $5354494C;
  ID_LINE = $4C494E45;

  ID_CTEX = $43544558;
  ID_DTEX = $44544558;
  ID_LTEX = $4C544558;
  ID_STEX = $53544558;
  ID_RTEX = $52544558;
  ID_TTEX = $54544558;
  ID_BTEX = $42544558;

  BEHAVIOR_LINEAR = 5;

{ TLwoSurfaceReader5 }

/// <summary>
///   add_clip. The original writes "*nclips++", which moves the pointer and not the count: the index
///   of the clip is what follows nclips in lwObject, the number of the surfaces read so far, and the
///   count of the clips stays zero. Conserved
/// </summary>
class function TLwoSurfaceReader5.AddClip(const AName: AnsiString; var AObject: TLwoObject): Integer;
var
  LClip: TLwoClip;
  LPosition: Integer;
begin
  LClip := System.Default(TLwoClip);
  LClip.Contrast.Value := 1.0;
  LClip.Brightness.Value := 1.0;
  LClip.Saturation.Value := 1.0;
  LClip.Gamma.Value := 1.0;
  LPosition := System.AnsiStrings.PosEx(AnsiString('(sequence)'), AName);
  if LPosition > 0 then
  begin
    // the original also cuts the character before the mark
    LClip.Kind := ID_ISEQ;
    LClip.Name := Copy(AName, 1, LPosition - 2);
    LClip.Digits := 3;
  end
  else
  begin
    LClip.Kind := ID_STIL;
    LClip.Name := AName;
  end;
  LClip.Index := Length(AObject.Surfaces);
  AObject.Clips := AObject.Clips + [LClip];
  Result := LClip.Index;
end;

/// <summary>add_tvel: three envelopes of two keys that move the centre of the texture</summary>
class function TLwoSurfaceReader5.AddVelocity(const APosition, AVelocity: array of Single;
  var AObject: TLwoObject): Integer;
var
  LEnvelope: TLwoEnvelope;
  LIndex, LCount: Integer;
  LStep: Single;
begin
  LCount := Length(AObject.Envelopes);
  for LIndex := 0 to 2 do
  begin
    LEnvelope := System.Default(TLwoEnvelope);
    SetLength(LEnvelope.Keys, 2);
    LEnvelope.Keys[0].Value := APosition[LIndex];
    LEnvelope.Keys[0].Shape := ID_LINE;
    LStep := AVelocity[LIndex] * 30.0;
    LEnvelope.Keys[1].Value := APosition[LIndex] + LStep;
    LEnvelope.Keys[1].Time := 1.0;
    LEnvelope.Keys[1].Shape := ID_LINE;
    LEnvelope.Index := LCount + LIndex + 1;
    LEnvelope.Kind := $0301 + LIndex;
    LEnvelope.Name := AnsiString('Position.') + AnsiChar(Ord('X') + LIndex);
    LEnvelope.Behavior[0] := BEHAVIOR_LINEAR;
    LEnvelope.Behavior[1] := BEHAVIOR_LINEAR;
    AObject.Envelopes := AObject.Envelopes + [LEnvelope];
  end;
  Result := LCount + 1;
end;

/// <summary>getbytes of a string sub chunk: up to the first zero byte</summary>
function TLwoSurfaceReader5.ReadString(const ASubChunk: TLwoSubChunk): AnsiString;
var
  LBytes: TBytes;
  LLength: Integer;
begin
  LBytes := FReader.ReadRest(ASubChunk);
  LLength := 0;
  while (LLength < Length(LBytes)) and (LBytes[LLength] <> 0) do
    Inc(LLength);
  if LLength = 0 then
    Exit('');
  SetString(Result, PAnsiChar(@LBytes[0]), LLength);
end;

procedure TLwoSurfaceReader5.CommitTexture;
begin
  case FChannel of
    ID_CTEX:
      FSurface.Channels.ColorTextures := FSurface.Channels.ColorTextures + [FTexture];
    ID_DTEX:
      FSurface.Channels.Diffuse.Textures := FSurface.Channels.Diffuse.Textures + [FTexture];
    ID_LTEX:
      FSurface.Channels.Luminosity.Textures := FSurface.Channels.Luminosity.Textures + [FTexture];
    ID_STEX:
      FSurface.Channels.Specularity.Textures := FSurface.Channels.Specularity.Textures + [FTexture];
    ID_RTEX:
      FSurface.Channels.Reflection.Value.Textures := FSurface.Channels.Reflection.Value.Textures + [FTexture];
    ID_TTEX:
      FSurface.Channels.Transparency.Value.Textures := FSurface.Channels.Transparency.Value.Textures + [FTexture];
    ID_BTEX:
      FSurface.Channels.Bump.Textures := FSurface.Channels.Bump.Textures + [FTexture];
  end;
  FChannel := 0;
end;

/// <summary>get_texture: the type and the projection come from the words of the name</summary>
procedure TLwoSurfaceReader5.BeginTexture(AChannel: Cardinal; const ASubChunk: TLwoSubChunk);
const
  PROJECTIONS: array[0..4] of AnsiString = ('Planar', 'Cylindrical', 'Spherical', 'Cubic', 'Front');
var
  LName: AnsiString;
  LIndex: Integer;
begin
  CommitTexture;
  FChannel := AChannel;
  LName := ReadString(ASubChunk);
  FTexture := System.Default(TLwoTexture);
  FTexture.Map.Size.Value[0] := 1.0;
  FTexture.Map.Size.Value[1] := 1.0;
  FTexture.Map.Size.Value[2] := 1.0;
  FTexture.Opacity.Value := 1.0;
  FTexture.Enabled := 1;
  if System.AnsiStrings.PosEx(AnsiString('Image Map'), LName) = 0 then
  begin
    FTexture.Kind := ID_PROC;
    FTexture.Procedural.Name := LName;
    Exit;
  end;
  FTexture.Kind := ID_IMAP;
  for LIndex := 0 to High(PROJECTIONS) do
    if System.AnsiStrings.PosEx(PROJECTIONS[LIndex], LName) > 0 then
    begin
      FTexture.ImageMap.Projection := LIndex;
      Break;
    end;
  FTexture.ImageMap.AntialiasStrength := 1.0;
  FTexture.ImageMap.Amplitude.Value := 1.0;
end;

procedure TLwoSurfaceReader5.NeedTexture;
begin
  // the original writes through an uninitialized pointer
  if FChannel = 0 then
    FReader.Fail('a texture sub chunk before the texture');
end;

procedure TLwoSurfaceReader5.ReadFlags;
var
  LFlags: Word;
begin
  LFlags := FReader.ReadU2;
  if (LFlags and 4) <> 0 then
    FSurface.Smooth := 1.56207;
  if (LFlags and 8) <> 0 then
    FSurface.Channels.ColorHilite.Value := 1.0;
  if (LFlags and 16) <> 0 then
    FSurface.Channels.ColorFilter.Value := 1.0;
  if (LFlags and 128) <> 0 then
    FSurface.Channels.DiffuseSharpness.Value := 0.5;
  if (LFlags and 256) <> 0 then
    FSurface.Channels.SideFlags := 3;
  if (LFlags and 512) <> 0 then
    FSurface.Channels.AdditiveTransparency.Value := 1.0;
end;

procedure TLwoSurfaceReader5.ReadTextureFlags;
var
  LFlags: Word;
  LAxis: SmallInt;
begin
  LFlags := FReader.ReadU2;
  // without an axis bit the original takes what is in its variable: here the X axis
  LAxis := 0;
  if (LFlags and 2) <> 0 then
    LAxis := 1;
  if (LFlags and 4) <> 0 then
    LAxis := 2;
  FTexture.Axis := LAxis;
  if FTexture.Kind = ID_IMAP then
    FTexture.ImageMap.Axis := LAxis
  else
    FTexture.Procedural.Axis := LAxis;
  if (LFlags and 8) <> 0 then
    FTexture.Map.CoordSys := 1;
  if (LFlags and 16) <> 0 then
    FTexture.Negative := 1;
  if (LFlags and 32) <> 0 then
    FTexture.ImageMap.PixelBlend := 1;
  if (LFlags and 64) <> 0 then
  begin
    FTexture.ImageMap.AntialiasStrength := 1.0;
    FTexture.ImageMap.AntialiasFlags := 1;
  end;
end;

function TLwoSurfaceReader5.ReadTextureSubChunk(const ASubChunk: TLwoSubChunk; var AObject: TLwoObject): Boolean;
var
  LVelocity: array[0..2] of Single;
  LIndex: Integer;
begin
  Result := True;
  case ASubChunk.Id of
    ID_CTEX, ID_DTEX, ID_LTEX, ID_STEX, ID_RTEX, ID_TTEX, ID_BTEX:
      BeginTexture(ASubChunk.Id, ASubChunk);
    $54464C47: // TFLG
      begin
        NeedTexture;
        ReadTextureFlags;
      end;
    $5453495A: // TSIZ
      begin
        NeedTexture;
        for LIndex := 0 to 2 do
          FTexture.Map.Size.Value[LIndex] := FReader.ReadF4;
      end;
    $54435452: // TCTR
      begin
        NeedTexture;
        for LIndex := 0 to 2 do
          FTexture.Map.Center.Value[LIndex] := FReader.ReadF4;
      end;
    $5446414C: // TFAL
      begin
        NeedTexture;
        for LIndex := 0 to 2 do
          FTexture.Map.Falloff.Value[LIndex] := FReader.ReadF4;
      end;
    $5456454C: // TVEL
      begin
        NeedTexture;
        for LIndex := 0 to 2 do
          LVelocity[LIndex] := FReader.ReadF4;
        FTexture.Map.Center.Envelope := AddVelocity(FTexture.Map.Center.Value, LVelocity, AObject);
      end;
    $54434C52: // TCLR
      begin
        NeedTexture;
        if FTexture.Kind = ID_PROC then
          for LIndex := 0 to 2 do
            FTexture.Procedural.Value[LIndex] := FReader.ReadU1 / 255.0;
      end;
    $5456414C: // TVAL
      begin
        NeedTexture;
        FTexture.Procedural.Value[0] := FReader.ReadI2 / 256.0;
      end;
    $54414D50: // TAMP
      begin
        NeedTexture;
        if FTexture.Kind = ID_IMAP then
          FTexture.ImageMap.Amplitude.Value := FReader.ReadF4;
      end;
    $54494D47: // TIMG
      begin
        NeedTexture;
        FTexture.ImageMap.Clip := AddClip(FReader.ReadName, AObject);
      end;
    $54414153: // TAAS
      begin
        NeedTexture;
        FTexture.ImageMap.AntialiasStrength := FReader.ReadF4;
        FTexture.ImageMap.AntialiasFlags := 1;
      end;
    $54524546: // TREF
      begin
        NeedTexture;
        FTexture.Map.RefObject := ReadString(ASubChunk);
      end;
    $544F5043: // TOPC
      begin
        NeedTexture;
        FTexture.Opacity.Value := FReader.ReadF4;
      end;
    $54465030: // TFP0
      begin
        NeedTexture;
        if FTexture.Kind = ID_IMAP then
          FTexture.ImageMap.WrapWidth.Value := FReader.ReadF4;
      end;
    $54465031: // TFP1
      begin
        NeedTexture;
        if FTexture.Kind = ID_IMAP then
          FTexture.ImageMap.WrapHeight.Value := FReader.ReadF4;
      end;
  else
    Result := False;
  end;
end;

procedure TLwoSurfaceReader5.ReadSubChunk(const ASubChunk: TLwoSubChunk; var AObject: TLwoObject);
const
  GLOSSINESS_DIVISOR: Single = 20.7944;
var
  LValue: Single;
  LRaw: Word;
  LShader: TLwoPlugin;
begin
  if ReadTextureSubChunk(ASubChunk, AObject) then
    Exit;
  case ASubChunk.Id of
    $434F4C52: // COLR
      begin
        LValue := FReader.ReadU1;
        FSurface.Red := LValue / 255.0;
        LValue := FReader.ReadU1;
        FSurface.Green := LValue / 255.0;
        LValue := FReader.ReadU1;
        FSurface.Blue := LValue / 255.0;
      end;
    $464C4147: // FLAG
      ReadFlags;
    $4C554D49: // LUMI
      FSurface.Channels.Luminosity.Value := FReader.ReadI2 / 256.0;
    $564C554D: // VLUM
      FSurface.Channels.Luminosity.Value := FReader.ReadF4;
    $44494646: // DIFF
      FSurface.Channels.Diffuse.Value := FReader.ReadI2 / 256.0;
    $56444946: // VDIF
      FSurface.Channels.Diffuse.Value := FReader.ReadF4;
    $53504543: // SPEC
      FSurface.Channels.Specularity.Value := FReader.ReadI2 / 256.0;
    $56535043: // VSPC
      FSurface.Channels.Specularity.Value := FReader.ReadF4;
    $474C4F53: // GLOS
      begin
        LRaw := FReader.ReadU2;
        // logf( 0 ) is minus infinity in C
        if LRaw = 0 then
          FSurface.Channels.Glossiness.Value := NegInfinity
        else
        begin
          LValue := Ln(LRaw);
          FSurface.Channels.Glossiness.Value := LValue / GLOSSINESS_DIVISOR;
        end;
      end;
    $534D414E: // SMAN
      FSurface.Smooth := FReader.ReadF4;
    $5245464C: // REFL
      FSurface.Channels.Reflection.Value.Value := FReader.ReadI2 / 256.0;
    $52464C54: // RFLT
      FSurface.Channels.Reflection.Options := FReader.ReadU2;
    $52494D47: // RIMG
      begin
        FSurface.Channels.Reflection.Clip := AddClip(FReader.ReadName, AObject);
        FSurface.Channels.Reflection.Options := 3;
      end;
    $5253414E: // RSAN
      FSurface.Channels.Reflection.SeamAngle := FReader.ReadF4;
    $5452414E: // TRAN
      FSurface.Channels.Transparency.Value.Value := FReader.ReadI2 / 256.0;
    $52494E44: // RIND
      FSurface.Channels.Eta.Value := FReader.ReadF4;
    $53484452: // SHDR
      begin
        LShader := System.Default(TLwoPlugin);
        LShader.Name := ReadString(ASubChunk);
        FSurface.Channels.Shaders := FSurface.Channels.Shaders + [LShader];
      end;
    $53444154: // SDAT
      begin
        if Length(FSurface.Channels.Shaders) = 0 then
          FReader.Fail('shader data before the shader');
        FSurface.Channels.Shaders[High(FSurface.Channels.Shaders)].Data := FReader.ReadRest(ASubChunk);
      end;
  end;
end;

function TLwoSurfaceReader5.Read(const AChunk: TBytes; AOffset: Integer; var AObject: TLwoObject): TLwoSurface;
var
  LSubChunk: TLwoSubChunk;
begin
  FSurface := TLwoSurface.Default;
  FChannel := 0;
  FReader := TLwoChunkReader.Create(AChunk, 'SURF', AOffset);
  try
    FSurface.Name := FReader.ReadName;
    while FReader.Position < Length(AChunk) do
    begin
      LSubChunk := FReader.OpenSubChunk;
      ReadSubChunk(LSubChunk, AObject);
      FReader.CloseSubChunk(LSubChunk);
    end;
    CommitTexture;
  finally
    FreeAndNil(FReader);
  end;
  Result := FSurface;
end;

end.
