{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - contract of the events of the scripts             }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.Events.Intf;

{$I DelphiDoom.ScriptHost.inc}

interface

type
  /// <summary>
  ///   The procedures of event that a script can have (OnTick, OnMapStart...). A script that
  ///   does not have the procedure does nothing; an exception of the script is a warning. Must
  ///   be in sync with DelphiDoom.ScriptHost.Events.Table
  /// </summary>
  IScriptEvents = interface
    ['{7D2A5E19-B806-4F3C-A1D4-96C83E0B5F72}']
    /// <summary>Forgets the procedures: there is no script</summary>
    procedure Clear;
    /// <summary>Finds the procedures in the script that is loaded</summary>
    procedure LinkEvents;
    /// <summary>
    /// Calls the OnActorDied procedure of the script, if it has one.
    /// </summary>
    /// <param name="AActor">Key of the actor that died.</param>
    /// <param name="AKiller">Key of the actor that killed it.</param>
    procedure ProcActorDied(AActor: Cardinal; AKiller: Cardinal);
    /// <summary>
    /// Calls the OnPlayerEnter procedure of the script, if it has one.
    /// </summary>
    /// <param name="APlayerNumber">Number of the player that entered the game.</param>
    procedure ProcPlayerEnter(APlayerNumber: Integer);
    /// <summary>
    /// Calls the OnPlayerDied procedure of the script, if it has one.
    /// </summary>
    /// <param name="APlayerNumber">Number of the player that died.</param>
    /// <param name="AKiller">Key of the actor that killed the player.</param>
    procedure ProcPlayerDied(APlayerNumber: Integer; AKiller: Cardinal);
    /// <summary>
    /// Calls the OnCrossLine procedure of the script, if it has one.
    /// </summary>
    /// <param name="AActor">Key of the actor that crossed the line.</param>
    /// <param name="ALine">Index of the line.</param>
    /// <param name="AOldSide">Side of the line the actor was on before crossing.</param>
    procedure ProcCrossLine(AActor: Cardinal; ALine: Integer; AOldSide: Integer);
    /// <summary>
    /// Calls the OnShootLine procedure of the script, if it has one.
    /// </summary>
    /// <param name="AActor">Key of the actor that shot the line.</param>
    /// <param name="ALine">Index of the line.</param>
    /// <param name="ASide">Side of the line that was hit.</param>
    procedure ProcShootLine(AActor: Cardinal; ALine: Integer; ASide: Integer);
    /// <summary>
    /// Calls the OnUseLine procedure of the script, if it has one.
    /// </summary>
    /// <param name="AActor">Key of the actor that used the line.</param>
    /// <param name="ALine">Index of the line.</param>
    /// <param name="ASide">Side of the line that was used.</param>
    procedure ProcUseLine(AActor: Cardinal; ALine: Integer; ASide: Integer);
    /// <summary>
    /// Calls the OnTick procedure of the script, if it has one.
    /// </summary>
    /// <param name="ATick">Tic counter passed to the script.</param>
    procedure ProcTick(ATick: Integer);
    /// <summary>
    /// Calls the OnTimerEverySecond procedure of the script, if it has one.
    /// </summary>
    /// <param name="ASecond">Second counter passed to the script.</param>
    procedure ProcTimerEverySecond(ASecond: Integer);
    /// <summary>
    /// Calls the OnTimerEveryMinute procedure of the script, if it has one.
    /// </summary>
    /// <param name="AMinute">Minute counter passed to the script.</param>
    procedure ProcTimerEveryMinute(AMinute: Integer);
    /// <summary>
    /// Calls the OnMapStart procedure of the script, if it has one.
    /// </summary>
    procedure ProcMapStart;
  end;

implementation

end.
