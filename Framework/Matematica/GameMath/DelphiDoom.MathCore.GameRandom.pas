{******************************************************************************}
{                                                                              }
{  DelphiDoom: math core library - the random numbers of the game              }
{  Copyright (C) 1993-1996 by id Software, Inc.                                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.MathCore.GameRandom;

{$I DelphiDoom.GameMath.inc}

{$Q-}
{$R-}

interface

uses
  System.SysUtils, DelphiDoom.MathCore.Types, DelphiDoom.MathCore.Intf,
  DelphiDoom.MathCore.EntropySource.Intf,
  DelphiDoom.MathCore.IntegerStack;

type
  /// <summary>
  ///   The tables and the indexes of the old m_rnd, with the state in the object. Needs a source
  ///   of unpredictable numbers only for NextUnpredictable.
  /// </summary>
  TGameRandom = class(TInterfacedObject, IGameRandom)
  private
    FEntropy: IEntropySource;
    FSavedPlayIndexes: TIntegerStack;
    FMenuIndex: Integer;
    FPlayIndex: Integer;
    FNonCompatibleIndex: Integer;
    FSystemIndex: Integer;
    FSystemSeed: Integer;
  public
    /// <summary>
    /// Creates the generator with the menu, play, non-compatible and system indexes at zero and
    /// an empty stack of saved play indexes.
    /// </summary>
    /// <param name="AEntropy">Source used only by NextUnpredictable; it may be nil if that method is never called.</param>
    constructor Create(const AEntropy: IEntropySource);
    destructor Destroy; override;
    /// <summary>
    /// Moves the menu index forward by one (wrapping at 256) and returns the table entry at the
    /// new index, in 0..255. Port of the old M_Random; independent from the play simulation.
    /// </summary>
    function NextMenu: Integer;
    /// <summary>
    /// Moves the play index forward by one (wrapping at 256) and returns the table entry at the
    /// new index, in 0..255. This is the sequence that demos and savegames depend on (the old
    /// P_Random).
    /// </summary>
    function NextPlay: Integer;
    /// <summary>
    /// Same table walk as NextPlay but on a separate index, for code that must not disturb the
    /// demo-compatible sequence (the old N_Random).
    /// </summary>
    function NextNonCompatible: Integer;
    /// <summary>
    /// Returns a number in 0..255 drawn from the injected entropy source. It is not repeatable
    /// and moves no index.
    /// </summary>
    function NextUnpredictable: Integer;
    /// <summary>
    /// Advances the system index by the system seed plus one, subtracting 10007 once if it passes
    /// the end, and returns that entry of the 10007-number system table (the old Sys_Random).
    /// </summary>
    function NextSystem: Integer;
    /// <summary>
    /// Moves the caller's index forward by one (wrapping at 256) and returns the table entry at
    /// the new index; the generator keeps no state for it (the old C_Random).
    /// </summary>
    /// <param name="AIndex">Index owned by the caller, updated in place.</param>
    function NextWithIndex(var AIndex: Integer): Integer;
    /// <summary>
    /// Returns the table entry for the low 8 bits of the seed. No index is read or moved (the old
    /// P_RandomFromSeed).
    /// </summary>
    function FromSeed(const ASeed: Integer): Integer;
    /// <summary>
    /// Sets the menu, play, non-compatible and system indexes to zero and drops every saved play
    /// index. The system seed is left unchanged.
    /// </summary>
    procedure Clear;
    /// <summary>
    /// Pushes the current play index on an internal stack, so that calls can nest (the old
    /// P_SaveRandom).
    /// </summary>
    procedure SavePlayIndex;
    /// <summary>
    /// Pops the last saved play index and makes it the current one.
    /// </summary>
    /// <returns>False, leaving the play index unchanged, when nothing was saved.</returns>
    function RestorePlayIndex: Boolean;
    /// <summary>
    /// Returns a random signed angle offset for a hitscan shot: the magnitude of the spread,
    /// converted with TTrigonometry.FixedToAngle, is scaled by (first - second) / 255 and
    /// rounded. Consumes two non-compatible random numbers.
    /// </summary>
    /// <param name="ASpread">Maximum spread as a 16.16 fixed point value; a negative value is treated by its absolute value.</param>
    /// <returns>The angle offset, in the angle units that FixedToAngle returns, between minus and plus the spread.</returns>
    function HitscanAngle(const ASpread: TFixed): Integer;
    /// <summary>
    /// Returns the slope (TTrigonometry.AngleToSlope) of the angle that HitscanAngle draws for
    /// the spread, so it consumes two non-compatible random numbers.
    /// </summary>
    /// <param name="ASpread">Maximum spread as a 16.16 fixed point value.</param>
    function HitscanSlope(const ASpread: TFixed): Integer;
    /// <summary>
    /// Returns the current index of the menu random sequence.
    /// </summary>
    function GetMenuIndex: Integer;
    /// <summary>
    /// Overwrites the menu index; the value is not wrapped until the next draw.
    /// </summary>
    procedure SetMenuIndex(const AValue: Integer);
    /// <summary>
    /// Returns the current index of the play random sequence, the value a savegame or demo
    /// records.
    /// </summary>
    function GetPlayIndex: Integer;
    /// <summary>
    /// Overwrites the play index, for example when loading a savegame; the value is not wrapped
    /// until the next draw.
    /// </summary>
    procedure SetPlayIndex(const AValue: Integer);
    /// <summary>
    /// Returns the current index of the non-compatible random sequence.
    /// </summary>
    function GetNonCompatibleIndex: Integer;
    /// <summary>
    /// Overwrites the non-compatible index; the value is not wrapped until the next draw.
    /// </summary>
    procedure SetNonCompatibleIndex(const AValue: Integer);
    /// <summary>
    /// Returns the position in the 10007-entry system table that NextSystem used last.
    /// </summary>
    function GetSystemIndex: Integer;
    /// <summary>
    /// Overwrites the system table position; NextSystem raises EMathCoreException if it leaves
    /// the table.
    /// </summary>
    procedure SetSystemIndex(const AValue: Integer);
    /// <summary>
    /// Returns the step that NextSystem adds, plus one, to the system index at every draw.
    /// </summary>
    function GetSystemSeed: Integer;
    /// <summary>
    /// Sets the seed that sets the step of NextSystem; it is not touched by Clear.
    /// </summary>
    procedure SetSystemSeed(const AValue: Integer);
  end;

implementation

uses
  DelphiDoom.MathCore.Trigonometry, DelphiDoom.MathCore.TableRandom,
  DelphiDoom.MathCore.TableSysRandom;

const
  SYS_RANDOM_SIZE = 10007;

resourcestring
  SSystemIndexOutOfRange = 'The index of the system random is out of the table';

{ TGameRandom }

constructor TGameRandom.Create(const AEntropy: IEntropySource);
begin
  inherited Create;
  FEntropy := AEntropy;
  FSavedPlayIndexes := TIntegerStack.Create;
end;

destructor TGameRandom.Destroy;
begin
  FSavedPlayIndexes.Free;
  inherited Destroy;
end;

function TGameRandom.NextMenu: Integer;
begin
  FMenuIndex := (FMenuIndex + 1) and $FF;
  Result := RANDOM_TABLE[FMenuIndex];
end;

function TGameRandom.NextPlay: Integer;
begin
  FPlayIndex := (FPlayIndex + 1) and $FF;
  Result := RANDOM_TABLE[FPlayIndex];
end;

function TGameRandom.NextNonCompatible: Integer;
begin
  FNonCompatibleIndex := (FNonCompatibleIndex + 1) and $FF;
  Result := RANDOM_TABLE[FNonCompatibleIndex];
end;

function TGameRandom.NextUnpredictable: Integer;
begin
  Result := FEntropy.Next(256);
end;

function TGameRandom.NextSystem: Integer;
begin
  FSystemIndex := FSystemIndex + FSystemSeed + 1;
  if FSystemIndex >= SYS_RANDOM_SIZE then
    FSystemIndex := FSystemIndex - SYS_RANDOM_SIZE;
  // the old code read outside the table here
  if (FSystemIndex < 0) or (FSystemIndex >= SYS_RANDOM_SIZE) then
    raise EMathCoreException.Create(SSystemIndexOutOfRange);
  Result := SYS_RANDOM_TABLE[FSystemIndex];
end;

function TGameRandom.NextWithIndex(var AIndex: Integer): Integer;
begin
  AIndex := (AIndex + 1) and $FF;
  Result := RANDOM_TABLE[AIndex];
end;

function TGameRandom.FromSeed(const ASeed: Integer): Integer;
begin
  Result := RANDOM_TABLE[ASeed and $FF];
end;

procedure TGameRandom.Clear;
begin
  FMenuIndex := 0;
  FPlayIndex := 0;
  FNonCompatibleIndex := 0;
  FSystemIndex := 0;
  FSavedPlayIndexes.Clear;
end;

procedure TGameRandom.SavePlayIndex;
begin
  FSavedPlayIndexes.Push(FPlayIndex);
end;

function TGameRandom.RestorePlayIndex: Boolean;
begin
  Result := FSavedPlayIndexes.Pop(FPlayIndex);
end;

function TGameRandom.HitscanAngle(const ASpread: TFixed): Integer;
var
  LFirst: Integer;
  LSpreadBam: Double;
begin
  // FixedToAngle does not work for negative numbers: take the absolute value
  if ASpread < 0 then
    LSpreadBam := TTrigonometry.FixedToAngle(-ASpread)
  else
    LSpreadBam := TTrigonometry.FixedToAngle(ASpread);
  LFirst := NextNonCompatible;
  Result := Round((LSpreadBam * (LFirst - NextNonCompatible)) / 255);
end;

function TGameRandom.HitscanSlope(const ASpread: TFixed): Integer;
begin
  Result := TTrigonometry.AngleToSlope(HitscanAngle(ASpread));
end;

function TGameRandom.GetMenuIndex: Integer;
begin
  Result := FMenuIndex;
end;

procedure TGameRandom.SetMenuIndex(const AValue: Integer);
begin
  FMenuIndex := AValue;
end;

function TGameRandom.GetPlayIndex: Integer;
begin
  Result := FPlayIndex;
end;

procedure TGameRandom.SetPlayIndex(const AValue: Integer);
begin
  FPlayIndex := AValue;
end;

function TGameRandom.GetNonCompatibleIndex: Integer;
begin
  Result := FNonCompatibleIndex;
end;

procedure TGameRandom.SetNonCompatibleIndex(const AValue: Integer);
begin
  FNonCompatibleIndex := AValue;
end;

function TGameRandom.GetSystemIndex: Integer;
begin
  Result := FSystemIndex;
end;

procedure TGameRandom.SetSystemIndex(const AValue: Integer);
begin
  FSystemIndex := AValue;
end;

function TGameRandom.GetSystemSeed: Integer;
begin
  Result := FSystemSeed;
end;

procedure TGameRandom.SetSystemSeed(const AValue: Integer);
begin
  FSystemSeed := AValue;
end;

end.
