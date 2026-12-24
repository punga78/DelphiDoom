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
//    External DLL model support
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

{$I Doom32.inc}

unit mdl_dllmodel;

interface

uses
  d_delphi,
  mdl_base,
  m_smartpointerlist,
  ps_dll;

type
  drawproc_t = function (const frm1, frm2: integer; const offs: float): boolean; stdcall;

type
  TDLLModel = class(TBaseModel)
  protected
    FName: string;
    FDrawProcs: TSmartPointerList;
    FLibs: TDStringList;
    FXOffset, FYOffset, FZOffset: float;
    FXScale, FYScale, FZScale: float;
    FInitialProcName: string;
    procedure LoadFrom(const ALibname: string);
  public
    constructor Create(const AName: string;
      const AXoffset, AYoffset, AZoffset: float;
      const AXscale, AYscale, AZscale: float;
      const AAdditionalframes: TDStringList); override;
    /// <summary>
    /// Loads the external procedural model library name with an initial procedure name; offsets and scales are divided by MAP_COEFF, and the extra frame libraries are loaded too.
    /// </summary>
    constructor CreateWithProc(const AName, AProc: string;
      const AXoffset, AYoffset, AZoffset: float;
      const AXscale, AYscale, AZscale: float;
      const AAdditionalframes: TDStringList); virtual;
    destructor Destroy; override;
    procedure Draw(const AFrm1, AFrm2: integer; const AOffset: float); override;
    procedure DrawSimple(const AFrm: integer); override;
  end;

implementation

uses
  Windows,
  dglOpenGL,
  gl_defs,
  i_system;

//==============================================================================
//
// TDLLModel.Create
//
//==============================================================================
constructor TDLLModel.Create(const AName: string;
  const AXoffset, AYoffset, AZoffset: float;
  const AXscale, AYscale, AZscale: float;
  const AAdditionalframes: TDStringList);
begin
  CreateWithProc(AName, '', AXoffset, AYoffset, AZoffset, AXscale, AYscale, AZscale, AAdditionalframes);
end;

//==============================================================================
//
// TDLLModel.CreateWithProc
//
//==============================================================================
constructor TDLLModel.CreateWithProc(const AName, AProc: string;
  const AXoffset, AYoffset, AZoffset: float;
  const AXscale, AYscale, AZscale: float;
  const AAdditionalframes: TDStringList);
var
  LI: integer;
begin
  Inherited Create(AName, AXoffset, AYoffset, AZoffset, AXscale, AYscale, AZscale, AAdditionalframes);
  TConsolePrinter.Printf('  Found external model %s'#13#10, [AName]);
  FName := AName;
  FInitialProcName := AProc;
  FXOffset := AXoffset / MAP_COEFF;
  FYOffset := AYoffset / MAP_COEFF;
  FZOffset := AZoffset / MAP_COEFF;
  FXScale := AXscale / MAP_COEFF;
  FYScale := AYscale / MAP_COEFF;
  FZScale := AZscale / MAP_COEFF;

  FDrawProcs := TSmartPointerList.Create;
  FLibs := TDStringList.Create;

  LoadFrom(AName);

  if Assigned(AAdditionalframes) then
    for LI := 0 to AAdditionalframes.Count - 1 do
      LoadFrom(AAdditionalframes.Strings[LI]);
end;

//==============================================================================
//
// TDLLModel.LoadFrom
//
//==============================================================================
procedure TDLLModel.LoadFrom(const ALibname: string);
var
  LHandle: NativeUInt;
  LProc: drawproc_t;
begin
  LProc := nil;
  LHandle := PS_PAKLoadDll(ALibname);
  if LHandle <> 0 then
  begin
    if FInitialProcName <> '' then
    begin
      LProc := GetProcAddress(LHandle, PAnsiChar(AnsiString(FInitialProcName)));
      if not assigned(LProc) then
        LProc := GetProcAddress(LHandle, PAnsiChar(AnsiString('_' + FInitialProcName)));
    end;
    if not assigned(LProc) then
    begin
      LProc := GetProcAddress(LHandle, 'draw');
      if not assigned(LProc) then
        LProc := GetProcAddress(LHandle, '_draw');
    end;
    if assigned(LProc) then
      FDrawProcs.AddItem(@LProc);
  end;
  if not Assigned(LProc) then
    I_Error('TDLLModel.LoadFrom(): Can not load model %s', [ALibname]);
  FLibs.Add(ALibname);
end;

//==============================================================================
//
// TDLLModel.Destroy
//
//==============================================================================
destructor TDLLModel.Destroy;
var
  LI: integer;
begin
  for LI := 0 to FLibs.Count - 1 do
    PS_PAKUnLoadDll(FLibs.Strings[LI]);

  FLibs.Free;
  FDrawProcs.Free;
  Inherited;
end;

//==============================================================================
//
// TDLLModel.Draw
//
//==============================================================================
procedure TDLLModel.Draw(const AFrm1, AFrm2: integer; const AOffset: float);
var
  LI: integer;
begin
  glMatrixMode(GL_MODELVIEW);
  glPushMatrix;
  glScalef(FXScale, FYScale, FZScale);
  glTranslatef(FXOffset, FYOffset, FZOffset);

  for LI := 0 to FDrawProcs.Count - 1 do
    if drawproc_t(FDrawProcs.List[LI])(AFrm1, AFrm2, AOffset) then
      Break;

  glPopMatrix;
end;

//==============================================================================
//
// TDLLModel.DrawSimple
//
//==============================================================================
procedure TDLLModel.DrawSimple(const AFrm: integer);
begin
  Draw(AFrm, AFrm, 0.0);
end;

end.
