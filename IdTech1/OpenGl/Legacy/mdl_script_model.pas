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
//  DDMODEL script host: the functions that a model script calls (PascalScript)
//  add commands to the list of Framework\Formati\Models (IModelCommandStream).
//
//------------------------------------------------------------------------------
//  Site  : https://sourceforge.net/projects/delphidoom/
//------------------------------------------------------------------------------

unit mdl_script_model;

{$I Doom32.inc}

interface

uses
  d_delphi,
  dglOpenGL,
  DelphiDoom.Models.Intf,
  DelphiDoom.Models.ModelCommandStream.Intf;

type
  /// <summary>
  ///   The routines of this unit as static methods with the names of the old free routines (issue #266): same unit,
  ///   no virtual call and no interface
  /// </summary>
  TModelScriptModelRoutines = class sealed
  strict private
    class function MDLS_HasStream(const AProcname: string): boolean; static;
  public
    /// <summary>Adds to a stream the geometry drawn by the script of a model</summary>
    class function MDL_AppendFromScript(const AStream: IModelCommandStream; const AScript: string): boolean; static;
    /// <summary>Script glBegin: starts a primitive of the model being built</summary>
    class procedure MDLS_glBegin(const AMode: GLenum); static;
    /// <summary>Script glEnd: ends the primitive</summary>
    class procedure MDLS_glEnd; static;
    /// <summary>Script glTexCoord2f: texture coordinates of the next vertex</summary>
    class procedure MDLS_glTexCoord2f(const AString, ATexture: GLfloat); static;
    /// <summary>Script glVertex3f: a vertex</summary>
    class procedure MDLS_glVertex3f(const AX, AY, AZ: GLfloat); static;
    /// <summary>Script glColor3f: colour of the next vertices</summary>
    class procedure MDLS_glColor3f(const AR, AG, AB: GLfloat); static;
    /// <summary>Script glColor4f: colour with transparency of the next vertices</summary>
    class procedure MDLS_glColor4f(const AR, AG, AB, AA: GLfloat); static;
    /// <summary>Script glNormal3f: normal of the next vertex</summary>
    class procedure MDLS_glNormal3f(const ANx, ANy, ANz: GLfloat); static;
    /// <summary>Script glMatrixMode: the matrix the next calls change</summary>
    class procedure MDLS_glMatrixMode(const AMode: Cardinal); static;
    /// <summary>Script glPushMatrix: saves the matrix</summary>
    class procedure MDLS_glPushMatrix; static;
    /// <summary>Script glPopMatrix: restores the matrix</summary>
    class procedure MDLS_glPopMatrix; static;
    /// <summary>Script glTranslatef: translation</summary>
    class procedure MDLS_glTranslatef(const AX, AY, AZ: GLfloat); static;
    /// <summary>Script glRotatef: rotation</summary>
    class procedure MDLS_glRotatef(const AA, AX, AY, AZ: GLfloat); static;
    /// <summary>Script glLoadIdentity: identity matrix</summary>
    class procedure MDLS_glLoadIdentity; static;
    /// <summary>Script glScalef: scaling</summary>
    class procedure MDLS_glScalef(const AX, AY, AZ: GLfloat); static;
    /// <summary>Script SetFrame: the frame that the next geometry belongs to</summary>
    class procedure MDLS_SetFrame(const AFrm: integer); static;
    /// <summary>Script CallFrame: draws another frame inside this one</summary>
    class procedure MDLS_CallFrame(const AFrm: integer); static;
  end;


implementation

uses
  DelphiDoom.Models.Types,
  mdl_script;

type
  /// <summary>
  ///   State of this unit (issue #277): the former unit variables as class variables and writable typed constants
  /// </summary>
  TModelScriptModelData = class sealed
  public
    class var
      currentcommandstream: IModelCommandStream;
  end;

//==============================================================================
//
// MDL_AppendFromScript
//
// Runs the script: its calls fill the list of commands, then the frames are found.
//
//==============================================================================
class function TModelScriptModelRoutines.MDL_AppendFromScript(const AStream: IModelCommandStream; const AScript: string): boolean;
begin
  TModelScriptModelData.currentcommandstream := AStream;
  try
    Result := TModelScriptRoutines.MDL_ExecuteScript(AScript);
    AStream.IdentifyFrames;
  finally
    TModelScriptModelData.currentcommandstream := nil;
  end;
end;

//==============================================================================
//
// MDLS_HasStream
//
//==============================================================================
class function TModelScriptModelRoutines.MDLS_HasStream(const AProcname: string): boolean;
begin
  Result := Assigned(TModelScriptModelData.currentcommandstream);
  if not Result then
    TDelphiRoutines.printf('%s(): No model loader available'#13#10, [AProcname]);
end;

//==============================================================================
// MDLS_glBegin
//
//-------------------------- PascalScript Functions ----------------------------
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glBegin(const AMode: GLenum);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glBegin') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_BEGIN, AMode);
end;

//==============================================================================
//
// MDLS_glEnd
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glEnd;
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glEnd') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_END);
end;

//==============================================================================
//
// MDLS_glTexCoord2f
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glTexCoord2f(const AString, ATexture: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glTexCoord2f') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_TEXCOORD2F, AString, ATexture);
end;

//==============================================================================
//
// MDLS_glVertex3f
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glVertex3f(const AX, AY, AZ: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glVertex3f') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_VERTEX3F, AX, AY, AZ);
end;

//==============================================================================
//
// MDLS_glColor3f
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glColor3f(const AR, AG, AB: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glColor3f') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_COLOR3F, AR, AG, AB);
end;

//==============================================================================
//
// MDLS_glColor4f
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glColor4f(const AR, AG, AB, AA: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glColor4f') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_COLOR4F, AR, AG, AB, AA);
end;

//==============================================================================
//
// MDLS_glNormal3f
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glNormal3f(const ANx, ANy, ANz: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glNormal3f') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_NORMAL3F, ANx, ANy, ANz);
end;

//==============================================================================
//
// MDLS_glMatrixMode
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glMatrixMode(const AMode: Cardinal);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glMatrixMode') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_MATRIXMODE, AMode);
end;

//==============================================================================
//
// MDLS_glPushMatrix
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glPushMatrix;
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glPushMatrix') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_PUSHMATRIX);
end;

//==============================================================================
//
// MDLS_glPopMatrix
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glPopMatrix;
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glPopMatrix') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_POPMATRIX);
end;

//==============================================================================
//
// MDLS_glTranslatef
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glTranslatef(const AX, AY, AZ: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glTranslatef') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_TRANSLATEF, AX, AY, AZ);
end;

//==============================================================================
//
// MDLS_glRotatef
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glRotatef(const AA, AX, AY, AZ: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glRotatef') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_ROTATEF, AA, AX, AY, AZ);
end;

//==============================================================================
//
// MDLS_glLoadIdentity
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glLoadIdentity;
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glLoadIdentity') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_LOADIDENTITY);
end;

//==============================================================================
//
// MDLS_glScalef
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_glScalef(const AX, AY, AZ: GLfloat);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_glScalef') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_SCALEF, AX, AY, AZ);
end;

//==============================================================================
//
// MDLS_SetFrame
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_SetFrame(const AFrm: integer);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_SetFrame') then
    Exit;
  TModelScriptModelData.currentcommandstream.CurrentFrame := AFrm;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_SETFRAME, AFrm);
end;

//==============================================================================
//
// MDLS_CallFrame
//
//==============================================================================
class procedure TModelScriptModelRoutines.MDLS_CallFrame(const AFrm: integer);
begin
  if not TModelScriptModelRoutines.MDLS_HasStream('MDLS_CallFrame') then
    Exit;
  TModelScriptModelData.currentcommandstream.AddCommand(MODEL_CMD_CALLFRAME, AFrm);
end;

end.
