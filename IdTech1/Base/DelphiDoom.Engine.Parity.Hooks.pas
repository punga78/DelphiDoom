{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the hooks of the parity tools                          }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Parity.Hooks;

{$I Doom32.inc}

interface

uses
  d_ticcmd;

type
  /// <summary>What the engine calls when the parity tools are on (the adapter of the tools implements it)</summary>
  IEngineParityHooks = interface
    ['{F1A92C60-3E85-4D17-B6A4-58C07D1E9F23}']
    /// <summary>The end of a tic of the game (P_Ticker)</summary>
    procedure AfterTick;
    /// <summary>The end of a frame, before it is shown (D_FinishUpdate)</summary>
    procedure AfterFrame;
    /// <summary>The command of the tic has been built; the pilot may replace it (TEngineNetServices.BuildTicCmd)</summary>
    procedure BuildTicCmd(ACommand: Pticcmd_t);
    /// <summary>Everything that was logged is in the files</summary>
    procedure Flush;
  end;

type
  /// <summary>The calls of the engine to the parity tools, as static methods (issue #266)</summary>
  // stile-ok: S05 the calls of the engine stay with the contract of the hooks
  TEngineParityCalls = class sealed
  public
    // writable typed constant ({$J+} of Doom32.inc): initialized data, released by the unit as the former variable
    const
      /// <summary>nil as long as no option of the tools is on: this is the only thing that the engine reads</summary>
      parity_hooks: IEngineParityHooks = nil;
    /// <summary>The end of a tic of the game, when the tools are on</summary>
    class procedure Parity_AfterTick; static;
    /// <summary>The end of a frame, when the tools are on</summary>
    class procedure Parity_AfterFrame; static;
    /// <summary>The command of a tic has been built, when the tools are on</summary>
    class procedure Parity_BuildTicCmd(ACommand: Pticcmd_t); static;
  end;

implementation

//==============================================================================
//
// Parity_AfterTick
//
//==============================================================================
class procedure TEngineParityCalls.Parity_AfterTick;
begin
  if Assigned(parity_hooks) then
    parity_hooks.AfterTick;
end;

//==============================================================================
//
// Parity_AfterFrame
//
//==============================================================================
class procedure TEngineParityCalls.Parity_AfterFrame;
begin
  if Assigned(parity_hooks) then
    parity_hooks.AfterFrame;
end;

//==============================================================================
//
// Parity_BuildTicCmd
//
//==============================================================================
class procedure TEngineParityCalls.Parity_BuildTicCmd(ACommand: Pticcmd_t);
begin
  if Assigned(parity_hooks) then
    parity_hooks.BuildTicCmd(ACommand);
end;

initialization

finalization
  // the program ends with Halt: what the logs still keep must reach the files
  if Assigned(TEngineParityCalls.parity_hooks) then
    TEngineParityCalls.parity_hooks.Flush;

end.
