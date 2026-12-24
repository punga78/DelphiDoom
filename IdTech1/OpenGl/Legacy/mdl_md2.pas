//------------------------------------------------------------------------------
//
//  DelphiDoom is a source port of the game Doom and it is
//  based on original Linux Doom as published by "id Software"
//  Copyright (C) 1993-1996 by id Software, Inc.
//  Copyright (C) 2004-2022 by Jim Valavanis
//
//  This program is free software; you can redistribute it and/or
//  modify it under the terms of the GNU General Public License
//  as published by the Free Software Foundation; either version 2
//  of the License, or (at your option) any later version.
//
//  This program is distributed in the hope that it will be useful,
//  but WITHOUT ANY WARRANTY; without even the implied warranty of
//  MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
//  GNU General Public License for more details.
//
//  You should have received a copy of the GNU General Public License
//  along with this program; if not, write to the Free Software
//  Foundation, Inc., 59 Temple Place - Suite 330, Boston, MA
//  02111-1307, USA.
//
//  DESCRIPTION:
//    External MD2 model support. The file is read by Framework\Formati\Models (IMd2Parser);
//    the model keeps the pointers to the vertexes of each frame and the OpenGL
//    display lists, and draws.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit mdl_md2;

interface

uses
  d_delphi,
  mdl_base,
  gl_types,
  DelphiDoom.Models.Intf,
  DelphiDoom.Models.Md2Model.Intf;

type
  TMD2Model = class(TBaseModel)
  protected
    FNumFrames: integer;
    FNumVertexes: integer;
    FData: IMd2Model;
    // the vertexes of each frame and the texture points: the memory is of fdata, the draw does
    // not call the interface
    FFrames: array of PGLVertex;
    FUV: PGLTexcoord;
    FPrecalc: PGLuintArray;
    FName: string;
    procedure RefreshFrames;
  public
    constructor Create(const AName: string;
      const AXoffset, AYoffset, AZoffset: float;
      const AXscale, AYscale, AZscale: float;
      const AAdditionalframes: TDStringList); override;
    destructor Destroy; override;
    /// <summary>
    /// Appends the frames of another MD2 model to this one; returns False when m is not a TMD2Model or its data cannot be merged.
    /// </summary>
    function MergeFrames(const AM: TBaseModel): boolean; virtual;
    procedure Draw(const AFrm1, AFrm2: integer; const AOffset: float); override;
    procedure DrawSimple(const AFrm: integer); override;
    /// <summary>Returns the first frame of the animation group with that index.</summary>
    function StartFrame(const AI: integer): integer; overload; virtual;
    /// <summary>Returns the last frame of the animation group with that index.</summary>
    function EndFrame(const AI: integer): integer; overload; virtual;
    /// <summary>
    /// Returns the first frame of the named group; retries with the name in upper case when the first lookup fails.
    /// </summary>
    function StartFrame(const AFrame: string): integer; overload; virtual;
    /// <summary>
    /// Returns the last frame of the named group; retries with the name in upper case when the first lookup fails.
    /// </summary>
    function EndFrame(const AFrame: string): integer; overload; virtual;
    /// <summary>Returns the name of the animation group with that index.</summary>
    function FrameName(const AI: integer): string; virtual;
  end;

implementation

uses
  SysUtils,
  dglOpenGL,
  doomdef,
{$IFDEF DEBUG}
  g_game,
{$ENDIF}
  i_system,
  w_folders,
  w_pak,
  gl_defs,
  DelphiDoom.Models.Types,
  DelphiDoom.Models.Factory;

//==============================================================================
//
// TMD2Model.Create
//
//==============================================================================
constructor TMD2Model.Create(const AName: string;
  const AXoffset, AYoffset, AZoffset: float;
  const AXscale, AYscale, AZscale: float;
  const AAdditionalframes: TDStringList);
var
  LStrm: TPakStream;
  LI: Integer;
  LM: TMD2Model;
  LPlacement: TModelPlacement;
  LBytes: TBytes;
begin
  Inherited;
  TConsolePrinter.Printf('  Found external model %s'#13#10, [AName]);
  FName := AName;
  FNumFrames := 0;
  FNumVertexes := 0;
  FUV := nil;
  // the offsets and the scales are in map units: the library gets them divided by MAP_COEFF
  LPlacement.OffsetX := AXoffset / MAP_COEFF;
  LPlacement.OffsetY := AYoffset / MAP_COEFF;
  LPlacement.OffsetZ := AZoffset / MAP_COEFF;
  LPlacement.ScaleX := AXscale / MAP_COEFF;
  LPlacement.ScaleY := AYscale / MAP_COEFF;
  LPlacement.ScaleZ := AZscale / MAP_COEFF;
  LStrm := TPakStream.Create(FName, pm_prefered, TGameDefState.gamedirectories);
  if LStrm.IOResult <> 0 then
  begin
    LStrm.Free;
    LStrm := TPakStream.Create(FName, pm_short, '', FOLDER_MODELS);
  end;
  if LStrm.IOResult <> 0 then
    I_Error('TMD2Model.Create(): Can not find model %s!', [FName]);

  SetLength(LBytes, LStrm.Size);
  if Length(LBytes) > 0 then
    LStrm.Read(LBytes[0], Length(LBytes));
  LStrm.Free;

  try
    // the reader of MD2 files has no state and no dependencies: one for each file
    FData := TModelsFactory.CreateMd2Parser.Parse(LBytes, LPlacement);
  except
    on E: EModelsException do
      I_Error('TMD2Model.Create(): %s (%s)', [E.Message, FName]);
  end;

  FNumFrames := FData.FrameCount;
  FNumVertexes := FData.VertexCount;
  RefreshFrames;
  FPrecalc := TDelphiRoutines.mallocz(FNumFrames * SizeOf(GLuint));

  if Assigned(AAdditionalframes) then
    for LI := 0 to AAdditionalframes.Count - 1 do
    begin
      LM := TMD2Model.Create(AAdditionalframes.strings[LI],
        AXoffset, AYoffset, AZoffset,
        AXscale, AYscale, AZscale, nil);
      if not MergeFrames(LM) then
        I_Error('TMD2Model.MergeFrames(): Can not merge model "%s" into model "%s"', [AAdditionalframes.strings[LI], FName]);
      LM.Free;
    end;

end;

//==============================================================================
//
// TMD2Model.RefreshFrames
//
//==============================================================================
procedure TMD2Model.RefreshFrames;
var
  LI: integer;
begin
  SetLength(FFrames, FData.FrameCount);
  for LI := 0 to FData.FrameCount - 1 do
    FFrames[LI] := PGLVertex(FData.GetFrameVertices(LI));
  FUV := PGLTexcoord(FData.GetTexCoords);
end;

//==============================================================================
//
// TMD2Model.MergeFrames
//
//==============================================================================
function TMD2Model.MergeFrames(const AM: TBaseModel): boolean;
var
  LModel: TMD2Model;
  LOldframes: integer;
  LI: integer;
begin
  if not (AM is TMD2Model) then
  begin
    Result := False;
    Exit;
  end;

  LModel := AM as TMD2Model;
  if not FData.MergeFrames(LModel.fdata) then
  begin
    Result := False;
    Exit;
  end;

  LOldframes := FNumFrames;
  FNumFrames := FData.FrameCount;

  TDelphiRoutines.realloc(pointer(FPrecalc),
    LOldframes * SizeOf(GLuint),
    FNumFrames * SizeOf(GLuint));
  for LI := LOldframes to FNumFrames - 1 do
    FPrecalc[LI] := 0;

  RefreshFrames;

  Result := True;
end;

//==============================================================================
//
// TMD2Model.Destroy
//
//==============================================================================
destructor TMD2Model.Destroy;
var
  LI: integer;
begin
  for LI := 0 to FNumFrames - 1 do
    if FPrecalc[LI] > 0 then
      glDeleteLists(FPrecalc[LI], 1);
  TDelphiRoutines.memfree(pointer(FPrecalc), FNumFrames * SizeOf(GLuint));
  FFrames := nil;
  FUV := nil;
  FData := nil;

  Inherited;
end;

//==============================================================================
//
// TMD2Model.Draw
//
//==============================================================================
procedure TMD2Model.Draw(const AFrm1, AFrm2: integer; const AOffset: float);
var
  LW2: float;
  LV1, LV2, LMark: PGLVertex;
  LX, LY, LZ: float;
  LCoord: PGLTexcoord;
begin
{$IFDEF DEBUG}
  TConsolePrinter.Printf('gametic=%d, frm1=%d, frm2=%d, offset=%2.2f'#13#10, [TGameSession.GameTic, AFrm1, AFrm2, AOffset]);
{$ENDIF}
  if (AFrm1 = AFrm2) or (AFrm2 < 0) or (AOffset < 0.01) then
  begin
    DrawSimple(AFrm1);
    exit;
  end;

  if AOffset > 0.99 then
  begin
    DrawSimple(AFrm2);
    exit;
  end;

  LW2 := 1.0 - AOffset;

  LV1 := FFrames[AFrm1];
  LMark := PGLVertex(NativeUInt(FFrames[AFrm1]) + NativeUInt(FNumVertexes) * SizeOf(GLVertex));
  LV2 := FFrames[AFrm2];
  LCoord := FUV;

  glBegin(GL_TRIANGLES);
    while NativeUInt(LV1) < NativeUInt(LMark) do
    begin
      LX := LV1.x * LW2 + LV2.x * AOffset;
      LY := LV1.y * LW2 + LV2.y * AOffset;
      LZ := LV1.z * LW2 + LV2.z * AOffset;
      glTexCoord2fv(@LCoord.u);
      glVertex3f(LX, LY, LZ);
      inc(LV1);
      inc(LV2);
      inc(LCoord);
    end;
  glEnd;
end;

//==============================================================================
//
// TMD2Model.DrawSimple
//
//==============================================================================
procedure TMD2Model.DrawSimple(const AFrm: integer);
var
  LI: integer;
  LVert: PGLVertex;
  LCoord: PGLTexcoord;
begin
  if FPrecalc[AFrm] > 0 then
    glCallList(FPrecalc[AFrm])
  else
  begin
    FPrecalc[AFrm] := glGenLists(1);

    glNewList(FPrecalc[AFrm], GL_COMPILE_AND_EXECUTE);

      LVert := FFrames[AFrm];
      LCoord := FUV;
      glBegin(GL_TRIANGLES);
        for LI := 0 to FNumVertexes - 1 do
        begin
          glTexCoord2f(LCoord.u, LCoord.v);
          glVertex3fv(@LVert.x);
          inc(LVert);
          inc(LCoord);
        end;
      glEnd;

    glEndList;
  end;
end;

//==============================================================================
//
// TMD2Model.StartFrame
//
//==============================================================================
function TMD2Model.StartFrame(const AI: integer): integer;
begin
  result := FData.GetGroupStartFrame(AI);
end;

//==============================================================================
//
// TMD2Model.EndFrame
//
//==============================================================================
function TMD2Model.EndFrame(const AI: integer): integer;
begin
  result := FData.GetGroupEndFrame(AI);
end;

//==============================================================================
//
// TMD2Model.StartFrame
//
//==============================================================================
function TMD2Model.StartFrame(const AFrame: string): integer;
begin
  result := StartFrame(FData.FindGroup(AFrame));
  if result = -1 then
    result := StartFrame(FData.FindGroup(TDelphiRoutines.strupper(AFrame)));
end;

//==============================================================================
//
// TMD2Model.EndFrame
//
//==============================================================================
function TMD2Model.EndFrame(const AFrame: string): integer;
begin
  result := EndFrame(FData.FindGroup(AFrame));
  if result = -1 then
    result := EndFrame(FData.FindGroup(TDelphiRoutines.strupper(AFrame)));
end;

//==============================================================================
//
// TMD2Model.FrameName
//
//==============================================================================
function TMD2Model.FrameName(const AI: integer): string;
begin
  result := FData.GetGroupName(AI);
end;

//------------------------------------------------------------------------------

end.
