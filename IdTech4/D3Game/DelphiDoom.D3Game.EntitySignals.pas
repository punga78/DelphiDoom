{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the signals of an entity                  }
{                                                                              }
{  Port of Doom 3 (id Software): game\Entity.h (signalList_t),                 }
{  Entity.cpp (idEntity::HasSignal, SetSignal, ClearSignalThread, the lists of }
{  Signal, and their part of Save and Restore).                                }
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
unit DelphiDoom.D3Game.EntitySignals;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.D3Game.Types, DelphiDoom.D3Game.SaveGame.Intf;

type

  /// <summary>
  ///   signalList_t: for each signal of an entity (<c>D3_SIG_*</c>) the threads that wait for it, in the order they
  ///   asked. The caller checks the range of the signals
  /// </summary>
  TD3EntitySignals = class
  strict private
    FHandlers: array [0 .. D3_NUM_SIGNALS - 1] of TArray<TD3SignalHandler>;
    function IndexOfThread(const ASignal, AThreadNum: Integer): Integer;
  public
    /// <summary>idEntity::HasSignal: a thread waits for the signal</summary>
    function Has(const ASignal: Integer): Boolean;
    /// <summary>
    ///   idEntity::SetSignal: a thread that already waits for the signal changes its function. False when
    ///   <c>D3_MAX_SIGNAL_THREADS</c> other threads wait for it
    /// </summary>
    function Add(const ASignal, AThreadNum: Integer; const AFunctionName: AnsiString): Boolean;
    /// <summary>idEntity::ClearSignalThread</summary>
    procedure RemoveThread(const ASignal, AThreadNum: Integer);
    /// <summary>
    ///   The handlers of the signal, which has none left: idEntity::Signal empties the list before it runs them, so that
    ///   a function that asks for the same signal does not run again at once
    /// </summary>
    function Take(const ASignal: Integer): TArray<TD3SignalHandler>;
    /// <summary>For each signal the count, then the number of the thread and the function of each</summary>
    procedure SaveTo(const ASave: ID3SaveGame);
    /// <summary>The restore of <c>SaveTo</c>; a count that cannot be is an error of the save</summary>
    procedure RestoreFrom(const ARestore: ID3RestoreGame);
    /// <summary>The functions of every handler, for the check of the restore</summary>
    function FunctionNames: TArray<AnsiString>;
  end;

implementation

uses
  System.SysUtils;

const
  SBadCount = 'idEntity::Restore: %d threads for a signal';

function TD3EntitySignals.IndexOfThread(const ASignal, AThreadNum: Integer): Integer;
begin
  for Result := 0 to High(FHandlers[ASignal]) do
    if FHandlers[ASignal][Result].ThreadNum = AThreadNum then
      Exit;
  Result := -1;
end;

function TD3EntitySignals.Has(const ASignal: Integer): Boolean;
begin
  Result := Length(FHandlers[ASignal]) > 0;
end;

function TD3EntitySignals.Add(const ASignal, AThreadNum: Integer; const AFunctionName: AnsiString): Boolean;
var
  LIndex: Integer;
  LHandler: TD3SignalHandler;
begin
  Result := True;
  LIndex := IndexOfThread(ASignal, AThreadNum);
  if LIndex >= 0 then
  begin
    FHandlers[ASignal][LIndex].FunctionName := AFunctionName;
    Exit;
  end;
  if Length(FHandlers[ASignal]) >= D3_MAX_SIGNAL_THREADS then
    Exit(False);
  LHandler.ThreadNum := AThreadNum;
  LHandler.FunctionName := AFunctionName;
  FHandlers[ASignal] := FHandlers[ASignal] + [LHandler];
end;

procedure TD3EntitySignals.RemoveThread(const ASignal, AThreadNum: Integer);
var
  LIndex: Integer;
begin
  LIndex := IndexOfThread(ASignal, AThreadNum);
  if LIndex >= 0 then
    Delete(FHandlers[ASignal], LIndex, 1);
end;

function TD3EntitySignals.Take(const ASignal: Integer): TArray<TD3SignalHandler>;
begin
  Result := FHandlers[ASignal];
  FHandlers[ASignal] := nil;
end;

procedure TD3EntitySignals.SaveTo(const ASave: ID3SaveGame);
var
  LSignal: Integer;
  LHandler: TD3SignalHandler;
begin
  for LSignal := 0 to High(FHandlers) do
  begin
    ASave.WriteInt(Length(FHandlers[LSignal]));
    for LHandler in FHandlers[LSignal] do
    begin
      ASave.WriteInt(LHandler.ThreadNum);
      ASave.WriteString(LHandler.FunctionName);
    end;
  end;
end;

procedure TD3EntitySignals.RestoreFrom(const ARestore: ID3RestoreGame);
var
  LSignal, LCount, LIndex: Integer;
begin
  for LSignal := 0 to High(FHandlers) do
  begin
    LCount := ARestore.ReadInt;
    if (LCount < 0) or (LCount > D3_MAX_SIGNAL_THREADS) then
      ARestore.Error(AnsiString(Format(SBadCount, [LCount])));
    FHandlers[LSignal] := nil;
    SetLength(FHandlers[LSignal], LCount);
    for LIndex := 0 to LCount - 1 do
    begin
      FHandlers[LSignal][LIndex].ThreadNum := ARestore.ReadInt;
      FHandlers[LSignal][LIndex].FunctionName := ARestore.ReadString;
    end;
  end;
end;

function TD3EntitySignals.FunctionNames: TArray<AnsiString>;
var
  LSignal: Integer;
  LHandler: TD3SignalHandler;
begin
  Result := nil;
  for LSignal := 0 to High(FHandlers) do
    for LHandler in FHandlers[LSignal] do
      Result := Result + [LHandler.FunctionName];
end;

end.
