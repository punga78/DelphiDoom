{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the usercmd that the session gives    }
{  to the game                                                                 }
{                                                                              }
{  Port of Doom 3 (id Software): of framework\Session.cpp                      }
{  (idSessionLocal::RunGameTic) the choice of the command of the local player  }
{  when no command demo is played: the buffered command of the tic with        }
{  com_asyncInput, the devices read now without it.                            }
{  Based on the Doom 3 GPL Source Code (id Software).                          }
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
unit DelphiDoom.Doom3.SessionUsercmds;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.D3Host.Input.Types, DelphiDoom.D3Host.Input.Intf, DelphiDoom.D3Game.Usercmds.Intf;

type
  /// <summary>
  ///   The usercmd of the local player in a game tic, from the usercmd generator of the engine: with
  ///   <c>com_asyncInput</c> the command that the async tic sampled (<c>TicCmd</c>), without it (the default) the
  ///   devices read at the game tic (<c>GetDirectUsercmd</c>). The session of the program runs one game tic per frame
  ///   on the tic number of the engine, so the tic asked is the one of <c>lastGameTic</c>.
  /// </summary>
  TD3SessionUsercmds = class(TInterfacedObject, ID3UsercmdSource)
  strict private
    FGenerator: ID3UsercmdGenerator;
    FCVars: ID3CVarValues;
  public
    /// <summary>On the generator and the cvars of the engine; <c>EArgumentNilException</c> without them</summary>
    constructor Create(const AGenerator: ID3UsercmdGenerator; const ACVars: ID3CVarValues);
    /// <summary>The command of the tic, read as <c>RunGameTic</c> reads it</summary>
    function TicCmd(const ATicNumber: Integer): TD3Usercmd;
  end;

implementation

uses
  System.SysUtils;

const
  SAsyncInput = 'com_asyncInput';

constructor TD3SessionUsercmds.Create(const AGenerator: ID3UsercmdGenerator; const ACVars: ID3CVarValues);
begin
  inherited Create;
  if not Assigned(AGenerator) then
    raise EArgumentNilException.Create('AGenerator');
  if not Assigned(ACVars) then
    raise EArgumentNilException.Create('ACVars');
  FGenerator := AGenerator;
  FCVars := ACVars;
end;

function TD3SessionUsercmds.TicCmd(const ATicNumber: Integer): TD3Usercmd;
begin
  // get a locally created command
  if FCVars.GetBool(SAsyncInput) then
    Result := FGenerator.TicCmd(ATicNumber)
  else
    Result := FGenerator.GetDirectUsercmd;
end;

end.
