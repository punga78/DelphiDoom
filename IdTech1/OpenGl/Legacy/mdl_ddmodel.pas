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
//    DelphiDoom procedural models (DDMODEL source, DMX binary): the commands are
//    in a list of Framework\Formati\Models (IModelCommandStream), the model keeps the OpenGL
//    display lists.
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit mdl_ddmodel;

interface

uses
  d_delphi,
  gl_types,
  mdl_base,
  DelphiDoom.Models.Intf,
  DelphiDoom.Models.ModelCommandStream.Intf;

type
  TDDModel = class(TBaseModel)
  protected
    FMdl: IModelCommandStream;
    FRenderer: IModelRenderer;
    FNumFrames: integer;
    FPrecalc: PGLuintArray;
    FName: string;
    FXOffset, FYOffset, FZOffset: float;
    FXScale, FYScale, FZScale: float;
    procedure LoadFrom(const AFn: string); virtual;
    procedure DrawSimpleIdx(const AIdx: integer); virtual;
  public
    constructor Create(const AName: string;
      const AXoffset, AYoffset, AZoffset: float;
      const AXscale, AYscale, AZscale: float;
      const AAdditionalframes: TDStringList); override;
    destructor Destroy; override;
    procedure Draw(const AFrm1, AFrm2: integer; const AOffset: float); override;
    procedure DrawSimple(const AFrm: integer); override;
  end;

implementation

uses
  SysUtils,
  dglOpenGL,
  doomdef,
  gl_defs,
  i_system,
  mdl_script_model,
  w_folders,
  w_pak,
  DelphiDoom.Models.Types,
  DelphiDoom.Models.Factory,
  DelphiDoom.Engine.Models.Renderer;

//==============================================================================
//
// TDDModel.Create
//
//==============================================================================
constructor TDDModel.Create(const AName: string;
  const AXoffset, AYoffset, AZoffset: float;
  const AXscale, AYscale, AZscale: float;
  const AAdditionalframes: TDStringList);
var
  LI: integer;
begin
  Inherited;
  TConsolePrinter.Printf('  Found external model %s'#13#10, [AName]);
  FName := AName;
  FXOffset := AXoffset / MAP_COEFF;
  FYOffset := AYoffset / MAP_COEFF;
  FZOffset := AZoffset / MAP_COEFF;
  FXScale := AXscale / MAP_COEFF;
  FYScale := AYscale / MAP_COEFF;
  FZScale := AZscale / MAP_COEFF;

  // an empty list of commands of Framework\Formati\Models: a value of this model, without dependencies
  FMdl := TModelsFactory.CreateCommandStream;
  FRenderer := TEngineModelRenderer.Create;
  FNumFrames := 0;
  FPrecalc := nil;

  LoadFrom(AName);

  if Assigned(AAdditionalframes) then
    for LI := 0 to AAdditionalframes.Count - 1 do
      LoadFrom(AAdditionalframes.Strings[LI]);

  FNumFrames := FMdl.FrameCount;

  FPrecalc := TDelphiRoutines.mallocz(FNumFrames * SizeOf(GLuint));
end;

//==============================================================================
//
// TDDModel.LoadFrom
//
//==============================================================================
procedure TDDModel.LoadFrom(const AFn: string);
var
  LStrm: TPakStream;
  LExt: string;
  LSource: TDStringList;
  LBytes: TBytes;
begin
  // JVAL: the file opened is always the one of the model, not fn (as the old code did)
  LStrm := TPakStream.Create(FName, pm_prefered, TGameDefState.gamedirectories);
  if LStrm.IOResult <> 0 then
  begin
    LStrm.Free;
    LStrm := TPakStream.Create(FName, pm_short, '', FOLDER_MODELS);
  end;
  if LStrm.IOResult <> 0 then
    I_Error('TDDModel.LoadFrom(): Can not find model %s!', [FName]);

  LExt := TDelphiRoutines.strupper(TDelphiRoutines.fext(AFn));
  if (LExt = '.DDMODEL') or (LExt = '.TXT') then
  begin
    LSource := TDStringList.Create;
    LSource.LoadFromStream(LStrm);
    TModelScriptModelRoutines.MDL_AppendFromScript(FMdl, LSource.Text);
    LSource.Free;
  end
  else if LExt = '.DMX' then
  begin
    SetLength(LBytes, LStrm.Size);
    if Length(LBytes) > 0 then
      LStrm.Read(LBytes[0], Length(LBytes));
    try
      FMdl.LoadFromBytes(LBytes);
    except
      on E: EModelsException do
        I_Error('TDDModel.LoadFrom(): %s (%s)', [E.Message, FName]);
    end;
  end
  else
    I_Error('TDDModel.LoadFrom(): Invalid model type %s!', [FName]);
  LStrm.Free;
end;

//==============================================================================
//
// TDDModel.Destroy
//
//==============================================================================
destructor TDDModel.Destroy;
var
  LI: integer;
begin
  for LI := 0 to FNumFrames - 1 do
    if FPrecalc[LI] > 0 then
      glDeleteLists(FPrecalc[LI], 1);

  TDelphiRoutines.memfree(pointer(FPrecalc), FNumFrames * SizeOf(GLuint));
  FMdl := nil;
  FRenderer := nil;

  Inherited;
end;

//==============================================================================
//
// TDDModel.Draw
//
//==============================================================================
procedure TDDModel.Draw(const AFrm1, AFrm2: integer; const AOffset: float);
var
  LIdx1, LIdx2: integer;
  LIdx: integer;
begin
  if (AFrm1 = AFrm2) or (AFrm2 < 0) or (AOffset < 0.01) then
  begin
    DrawSimple(AFrm1);
    Exit;
  end;
  if AOffset > 0.999 then
  begin
    DrawSimple(AFrm2);
    exit;
  end;

  LIdx1 := FMdl.IndexOfFrame(AFrm1);
  LIdx2 := FMdl.IndexOfFrame(AFrm2);

  if (LIdx1 >= 0) and (LIdx2 >= 0) then
  begin
    LIdx := Round(LIdx1 * (1.0 - AOffset) + LIdx2 * AOffset);
    DrawSimpleIdx(LIdx);
    Exit;
  end;

  if LIdx1 >= 0 then
  begin
    DrawSimpleIdx(LIdx1);
    Exit;
  end;

  if LIdx2 >= 0 then
  begin
    DrawSimpleIdx(LIdx2);
    Exit;
  end;
end;

//==============================================================================
//
// TDDModel.DrawSimpleIdx
//
//==============================================================================
procedure TDDModel.DrawSimpleIdx(const AIdx: integer);
begin
  if FPrecalc[AIdx] > 0 then
    glCallList(FPrecalc[AIdx])
  else
  begin
    FPrecalc[AIdx] := glGenLists(1);

    glNewList(FPrecalc[AIdx], GL_COMPILE_AND_EXECUTE);

    glMatrixMode(GL_MODELVIEW);
    glPushMatrix;
    glScalef(FXScale, FYScale, FZScale);
    glTranslatef(FXOffset, FYOffset, FZOffset);

    FMdl.Play(FMdl.Frames[AIdx], FRenderer);

    glPopMatrix;

    glEndList;
  end;
end;

//==============================================================================
//
// TDDModel.DrawSimple
//
//==============================================================================
procedure TDDModel.DrawSimple(const AFrm: integer);
var
  LIdx: integer;
begin
  LIdx := FMdl.IndexOfFrame(AFrm);
  if LIdx >= 0 then
  begin
    DrawSimpleIdx(LIdx);
    Exit;
  end;
  if FMdl.FrameCount = 1 then
    DrawSimpleIdx(0);
end;

end.
