{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer - the state of a new GL context              }
{                                                                              }
{  GL_SetDefaultState of renderer\tr_init.c. Based on the Quake III Arena GPL  }
{  Source Code (id Software). Copyright (C) 1999-2005 Id Software, Inc. This   }
{  unit is derived from the Quake III Arena source code and is therefore       }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Backend.Gl.DefaultState;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Render.Backend.Gl.Api;

type
  /// <summary>
  ///   What the backend takes for granted of the context (TQ3GlState and TQ3GlDispatchSink start from it): to be
  ///   applied once, on a new context, before the first frame. The texture filters (GL_TextureMode) are not here:
  ///   they are of the textures, which are made when they are loaded
  /// </summary>
  TQ3GlDefaultState = class sealed
  public
    /// <summary>GL_SetDefaultState on the context that is current</summary>
    class procedure Apply(const AApi: IQ3GlApi); static;
  end;

implementation

uses
  DelphiDoom.Q3Render.Backend.Gl;

const
  GL_SMOOTH = $1D01;
  GL_SCISSOR_TEST = $0C11;

class procedure TQ3GlDefaultState.Apply(const AApi: IQ3GlApi);
begin
  if not Assigned(AApi) then
    raise EArgumentNilException.Create('AApi');
  AApi.ClearDepth(1.0);
  AApi.CullFace(GL_FRONT);
  AApi.Color4(1, 1, 1, 1);
  // the second texture unit (GL_SelectTexture moves the server and the client side)
  AApi.ActiveTexture(GL_TEXTURE1_ARB);
  AApi.ClientActiveTexture(GL_TEXTURE1_ARB);
  AApi.TexEnv(GL_TEXTURE_ENV, GL_TEXTURE_ENV_MODE, GL_MODULATE);
  AApi.Disable(GL_TEXTURE_2D);
  AApi.ActiveTexture(GL_TEXTURE0_ARB);
  AApi.ClientActiveTexture(GL_TEXTURE0_ARB);
  AApi.Enable(GL_TEXTURE_2D);
  AApi.TexEnv(GL_TEXTURE_ENV, GL_TEXTURE_ENV_MODE, GL_MODULATE);
  AApi.ShadeModel(GL_SMOOTH);
  AApi.DepthFunc(GL_LEQUAL);
  // the vertex array is always on, the colour and texture arrays go on and off around the draws
  AApi.EnableClientState(GL_VERTEX_ARRAY);
  AApi.PolygonMode(GL_FRONT_AND_BACK, GL_FILL);
  AApi.DepthMask(True);
  AApi.Disable(GL_DEPTH_TEST);
  AApi.Enable(GL_SCISSOR_TEST);
  AApi.Disable(GL_CULL_FACE);
  AApi.Disable(GL_BLEND);
end;

end.
