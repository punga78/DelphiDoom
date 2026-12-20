{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the pending errors of GL                       }
{                                                                              }
{  Port of GL_CheckErrors of renderer\RenderSystem_init.cpp (id Software,      }
{  Doom 3, GPL v3).                                                            }
{  Copyright (C) 1999-2011 id Software LLC, a ZeniMax Media company.           }
{                                                                              }
{  This unit is derived from the Doom 3 GPL source code and is therefore       }
{  available under the GNU General Public License, version 3 or (at your       }
{  option) any later version, with the additional terms of the Doom 3 Source   }
{  Code License (Reference\doom3\COPYING.txt: preservation of legal notices    }
{  and trademarks, no use of the licensors' names for publicity, warranty      }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Backend.GlErrorCheck;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.GlDevice.Intf;

type
  /// <summary>GL_CheckErrors: the errors that GL has pending</summary>
  TD3GlErrorCheck = class sealed
  public
    /// <summary>
    ///   Reads up to 10 pending errors (glGetError until GL_NO_ERROR) and, unless AIgnore (r_ignoreGLErrors), gives
    ///   each one to the log as the line "GL_CheckErrors: name"
    /// </summary>
    class procedure Check(const ADevice: ID3GlDevice; const ALog: ILog; const AIgnore: Boolean); static;
  end;

implementation

uses
  System.SysUtils,
  dglOpenGL;

const
  // the text of common->Printf in RenderSystem_init.cpp
  SCheckErrors = 'GL_CheckErrors: %s';

{ TD3GlErrorCheck }

class procedure TD3GlErrorCheck.Check(const ADevice: ID3GlDevice; const ALog: ILog; const AIgnore: Boolean);
var
  LIndex: Integer;
  LError: Cardinal;
  LName: string;
begin
  // check for up to 10 errors pending
  for LIndex := 1 to 10 do
  begin
    LError := ADevice.GetError;
    if LError = GL_NO_ERROR then
      Exit;
    case LError of
      GL_INVALID_ENUM: LName := 'GL_INVALID_ENUM';
      GL_INVALID_VALUE: LName := 'GL_INVALID_VALUE';
      GL_INVALID_OPERATION: LName := 'GL_INVALID_OPERATION';
      GL_STACK_OVERFLOW: LName := 'GL_STACK_OVERFLOW';
      GL_STACK_UNDERFLOW: LName := 'GL_STACK_UNDERFLOW';
      GL_OUT_OF_MEMORY: LName := 'GL_OUT_OF_MEMORY';
    else
      LName := IntToStr(Integer(LError));
    end;
    if not AIgnore then
      ALog.Info(Format(SCheckErrors, [LName]));
  end;
end;

end.
