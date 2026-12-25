{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - composition of the 3D models of Speed Haste (OpenGL)   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom, GLSpeed)     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Speed.GlComposition;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.Speed.FileSource.Intf;

/// <summary>
///   The part of the composition root of GLSpeedHaste32 alone: ComposeEngine calls it under the defines SPEED
///   and OPENGL. It gives gl_models the format I3D (gld_ConfigureModelFormats): the models of SPEEDH.JCL read
///   from AFiles (the converter of ComposeSpeed), the cars of the race with their tires and their livery.
/// </summary>
procedure ComposeSpeedModels(const ALog: ILog; const AFiles: ISpeedFileSource);

implementation

uses
  System.SysUtils,
  dglOpenGL,
  gl_defs,
  gl_models,
  gl_tex,
  DelphiDoom.Engine.Speed.CarAppearances,
  DelphiDoom.Engine.Speed.ModelFormats;

procedure ComposeSpeedModels(const ALog: ILog; const AFiles: ISpeedFileSource);
begin
  gld_ConfigureModelFormats(TEngineSpeedModelFormats.Create(AFiles, TEngineSpeedCarAppearances.Create, ALog,
    MAP_COEFF,
    function: GLint
    begin
      // the option is read from the .ini after the composition: it is asked when a texture is made
      Result := TGlDefsState.gl_tex_format;
    end,
    procedure
    begin
      TGlTextureRoutines.gld_ResetLastTexture;
    end));
end;

end.
