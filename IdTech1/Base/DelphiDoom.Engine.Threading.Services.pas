{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - what the thread runners ask of the engine              }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Engine.Threading.Services;

{$I Doom32.inc}

interface

uses
  DelphiDoom.Threading.Intf,
  DelphiDoom.Threading.WorkerMemoryOps.Intf, DelphiDoom.Threading.WorkerMessages.Intf;

type
  /// <summary>
  ///   One object that answers the two contracts of the thread runners: the messages go to
  ///   I_Warning and I_Error, and the memory primitives are the ones of d_delphi (so a chunk is
  ///   filled exactly as the single thread fills it)
  /// </summary>
  TEngineThreadServices = class(TInterfacedObject, IWorkerMessages, IWorkerMemoryOps)
  public
    /// <summary>
    ///   Writes AText to the warning log of the engine (I_Warning).
    /// </summary>
    procedure Warning(const AText: string);
    /// <summary>
    ///   Reports AText with I_Error, which stops the game with a fatal error.
    /// </summary>
    procedure Error(const AText: string);
    /// <summary>
    ///   Clears ACount bytes at ADest to zero with the ZeroMemory of d_delphi.
    /// </summary>
    procedure Zero(ADest: Pointer; ACount: Integer);
    /// <summary>
    ///   Sets ACount bytes at ADest to the byte AValue with memset of d_delphi, so a chunk is filled as the single
    ///   thread code does.
    /// </summary>
    procedure Fill(ADest: Pointer; AValue, ACount: Integer);
    /// <summary>
    ///   Fills ACount 32 bit integers at ADest with AValue using memseti of d_delphi.
    /// </summary>
    procedure FillInteger(ADest: Pointer; AValue, ACount: Integer);
    /// <summary>
    ///   Copies ACount bytes from ASource to ADest with memcpy of d_delphi; the blocks must not overlap.
    /// </summary>
    procedure Copy(ADest, ASource: Pointer; ACount: Integer);
  end;

implementation

uses
  d_delphi,
  i_system;

{ TEngineThreadServices }

procedure TEngineThreadServices.Warning(const AText: string);
begin
  I_Warning(AText);
end;

procedure TEngineThreadServices.Error(const AText: string);
begin
  I_Error(AText);
end;

procedure TEngineThreadServices.Zero(ADest: Pointer; ACount: Integer);
begin
  d_delphi.ZeroMemory(ADest, ACount);
end;

procedure TEngineThreadServices.Fill(ADest: Pointer; AValue, ACount: Integer);
begin
  TDelphiRoutines.memset(ADest, AValue, ACount);
end;

procedure TEngineThreadServices.FillInteger(ADest: Pointer; AValue, ACount: Integer);
begin
  TDelphiRoutines.memseti(ADest, AValue, ACount);
end;

procedure TEngineThreadServices.Copy(ADest, ASource: Pointer; ACount: Integer);
begin
  TDelphiRoutines.memcpy(ADest, ASource, ACount);
end;

end.
