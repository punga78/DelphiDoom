{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - how fast the main loop runs                 }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): Com_Frame and   }
{  Com_ModifyMsec (common.c). Copyright (C) 1999-2005 Id Software, Inc. This   }
{  unit is derived from the Quake III Arena source code and is therefore       }
{  available under the GNU General Public License, version 2 or (at your       }
{  option) any later version.                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.FramePacing;
{$I DelphiDoom.Quake3.inc}

interface

type
  /// <summary>
  ///   The length of a frame of the main loop. With a window the program is a client and com_maxfps says how fast it
  ///   goes; without, it is a dedicated server and goes at sv_fps
  /// </summary>
  TQ3FramePacing = class
  public
    const
      /// <summary>The default of com_maxfps</summary>
      DEFAULT_MAX_FPS = '85';
    /// <summary>minMsec of a client: 1000 / com_maxfps, 1 when com_maxfps does not limit</summary>
    class function ClientMinMilliseconds(AMaxFps: Integer): Integer; static;
    /// <summary>SV_FrameMsec, the length of a frame of a dedicated server</summary>
    class function ServerMinMilliseconds(AServerFps: Integer): Integer; static;
    /// <summary>
    ///   Com_ModifyMsec of a client: a game of this process does not let a hitch move the players far, a client
    ///   of a server elsewhere keeps the time it lost
    /// </summary>
    class function ClientClampMilliseconds(AServerRunning: Boolean): Integer; static;
  end;

implementation

uses
  System.Math;

const
  LOCAL_CLAMP_MILLISECONDS = 200;
  REMOTE_CLAMP_MILLISECONDS = 5000;

class function TQ3FramePacing.ClientMinMilliseconds(AMaxFps: Integer): Integer;
begin
  Result := 1;
  if AMaxFps > 0 then
    Result := Max(1, 1000 div AMaxFps);
end;

class function TQ3FramePacing.ServerMinMilliseconds(AServerFps: Integer): Integer;
begin
  Result := 1000 div Max(1, AServerFps);
end;

class function TQ3FramePacing.ClientClampMilliseconds(AServerRunning: Boolean): Integer;
begin
  if AServerRunning then
    Result := LOCAL_CLAMP_MILLISECONDS
  else
    Result := REMOTE_CLAMP_MILLISECONDS;
end;

end.
