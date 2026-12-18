{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the start of the game with the OpenGL renderer         }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.GlRendererStartup;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Scanner.Preprocessor.Intf,
  DelphiDoom.Scanner.ScriptGameDefines.Intf,
  DelphiDoom.Engine.Nodes.Intf,
  DelphiDoom.Engine.Renderer.Startup.Intf;

type
  /// <summary>
  ///   IEngineRendererStartup of the OpenGL renderer: the text of the branches with OPENGL of the
  ///   four d_main.pas
  /// </summary>
  TEngineGlRendererStartup = class(TInterfacedObject, IEngineRendererStartup)
  strict private
    FGlbsp: IEngineGlbspRunner;
  public
    /// <summary>The start of the game with the OpenGL renderer</summary>
    /// <param name="AGlbsp">Builds the GL nodes of a file added at startup that has none (D_AddFile)</param>
    constructor Create(const AGlbsp: IEngineGlbspRunner);
    /// <summary>gl_fullscreen: True with -fullscreen, False with -nofullscreen or -windowed</summary>
    procedure ReadFullScreenParameters;
    /// <summary>Nothing: OpenGL has no parameter of its own here</summary>
    procedure ReadRendererParameters;
    /// <summary>Nothing: the OpenGL window does not read WINDOWWIDTH and WINDOWHEIGHT</summary>
    procedure ApplyScreenSize(const AWidth, AHeight: Integer);
    /// <summary>The define OPENGL</summary>
    procedure AddScriptDefines(const ADefines: IScriptGameDefines);
    /// <summary>
    ///   With autoloadgwafiles, the .GWA of a .WAD: next to it, else in DATA\BSP, else built there
    ///   with glBSP; empty if there is none
    /// </summary>
    function GlNodesFile(const AWadFile: string): string;
    /// <summary>GL_InitGraphics of gl_main.pas</summary>
    procedure InitGraphics;
  end;

implementation

uses
  System.SysUtils,
  d_delphi,
  doomdef,
  d_main,
  m_argv,
  gl_main;

const
  SGlbspIsNil = 'TEngineGlRendererStartup: the glBSP runner is nil';

{ TEngineGlRendererStartup }

constructor TEngineGlRendererStartup.Create(const AGlbsp: IEngineGlbspRunner);
begin
  inherited Create;
  if not Assigned(AGlbsp) then
    raise EArgumentNilException.Create(SGlbspIsNil);
  FGlbsp := AGlbsp;
end;

procedure TEngineGlRendererStartup.ReadFullScreenParameters;
var
  LParameter: Integer;
begin
  LParameter := TArgvRoutines.M_CheckParm('-fullscreen');
  if (LParameter <> 0) and (LParameter <= TArgvRoutines.myargc - 1) then
    TGameDefState.gl_fullscreen := True;

  LParameter := TArgvRoutines.M_CheckParm('-nofullscreen');
  if LParameter = 0 then
    LParameter := TArgvRoutines.M_CheckParm('-windowed');
  if (LParameter <> 0) and (LParameter <= TArgvRoutines.myargc - 1) then
    TGameDefState.gl_fullscreen := False;
end;

procedure TEngineGlRendererStartup.ReadRendererParameters;
begin
  // nothing: -fake3d is a parameter of the software renderer
end;

procedure TEngineGlRendererStartup.ApplyScreenSize(const AWidth, AHeight: Integer);
begin
  // nothing: the size of the OpenGL window comes from gl_main.pas
end;

procedure TEngineGlRendererStartup.AddScriptDefines(const ADefines: IScriptGameDefines);
begin
  ADefines.Add('OPENGL');
end;

function TEngineGlRendererStartup.GlNodesFile(const AWadFile: string): string;
var
  LPath: string;
  LExtension: string;
  LLength: Integer;
  LGwaFile: string;
begin
  Result := '';
  // JVAL: If exists automatically loads GWA file
  // GL_xxxx lumps has lower priority from GWA files, that's for we
  // first add the *.GWA file.
  if TMainRoutines.autoloadgwafiles then
  begin
    LExtension := TDelphiRoutines.strupper(TDelphiRoutines.fext(AWadFile));
    if LExtension = '.WAD' then
    begin
      LGwaFile := AWadFile;
      LLength := Length(LGwaFile);
      LGwaFile[LLength - 2] := 'G';
      LGwaFile[LLength - 1] := 'W';
      LGwaFile[LLength] := 'A';
      if TDelphiRoutines.fexists(LGwaFile) then
        Result := LGwaFile
      else
      begin
        LPath := TArgvRoutines.M_SaveFileName('DATA\');
        TDelphiRoutines.MkDir(LPath);
        LPath := LPath + 'BSP\';
        TDelphiRoutines.MkDir(LPath);
        LGwaFile := LPath + TDelphiRoutines.fname(LGwaFile);
        if TDelphiRoutines.fexists(LGwaFile) then
          Result := LGwaFile
        else if FGlbsp.BuildGlFriendly(AWadFile, LGwaFile) then
          Result := LGwaFile;
      end;
    end;
  end;
end;

procedure TEngineGlRendererStartup.InitGraphics;
begin
  TGlMainRoutines.GL_InitGraphics;
end;

end.
