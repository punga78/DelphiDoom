{******************************************************************************}
{                                                                              }
{  DelphiDoom: war library - what the training states tell the AI               }
{                                                                              }
{  Port of war1 (acoto87/war1), war_state_machine_train.c (the call of          }
{  wai_applyUnitRequestProgress), (c) 2019 Alejandro Coto Gutierrez, zlib       }
{  License (see Games\War\LICENSE-war1.txt). This is an altered version.       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.War.Ai.Intf;

{$I DelphiDoom.War.inc}

interface

uses
  System.Classes;

type
  /// <summary>
  ///   The only thing the model asks of the AI: a training ordered by an AI request has been paid, so the request counts
  ///   one more unit. It is called once per purchase, never per unit and per tic. The handle is
  ///   TWarComputerPlayers.MakeHandle(player, command id); 0 means "no request"
  /// </summary>
  IWarAiProgress = interface
    /// <summary>Advances the progress of the unit request identified by the handle.</summary>
    ['{6B4C1E7A-3D55-4B0E-9E0C-1D2F6A87C3A1}']
    procedure UnitRequestProgress(AHandle: Cardinal);
  end;

  /// <summary>
  ///   What the tic of the world asks of the computer players: wai_updateAIPlayers, run once per tic after the orders of the
  ///   human player and before the requests of change of the states are processed (the order of wmap_updateMap)
  /// </summary>
  // stile-ok: S05 unit *.Intf: i contratti piccoli dell'IA stanno insieme
  IWarComputerUpdate = interface
    /// <summary>Updates every computer-controlled player.</summary>
    ['{0F8E0B52-7C1B-4F0D-8A55-4C9B6D2E31B7}']
    procedure UpdateComputerPlayers;
  end;

  /// <summary>
  ///   The state of the computer players as the snapshot of a saved game takes it (issue #253): how far the script of
  ///   each one has got and the commands that run or wait. A world whose computer players do not have it is not
  ///   snapshot
  /// </summary>
  IWarComputerState = interface
    ['{2E6B9D40-8A17-4C3F-B5E2-71D4A9C06F83}']
    /// <summary>Writes the state, to be asked between two tics</summary>
    procedure SaveTo(const AStream: TStream);
    /// <summary>
    ///   Takes back what SaveTo wrote, on players made the same way (the same players, the same races). EWarException
    ///   for data of other players or damaged, EReadError if they end too soon
    /// </summary>
    procedure LoadFrom(const AStream: TStream);
  end;

implementation

end.
