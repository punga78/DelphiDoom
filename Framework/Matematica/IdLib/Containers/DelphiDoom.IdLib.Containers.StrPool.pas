{******************************************************************************}
{                                                                              }
{  DelphiDoom: idLib containers - TIdStrPool, the pool of shared strings       }
{                                                                              }
{  Port of idLib (id Software, Doom 3, GPL v3): idlib\containers\StrPool.h.    }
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
unit DelphiDoom.IdLib.Containers.StrPool;

{$I DelphiDoom.IdLib.Containers.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.IdLib.Containers.HashIndex;

type
  TIdStrPool = class;

  /// <summary>A string of a pool with the number of its users (idPoolStr)</summary>
  TIdPoolStr = class
  private
    FText: AnsiString;
    FPool: TIdStrPool;
    FNumUsers: Integer;
  public
    /// <summary>
    /// The pooled string. Equal strings handed out by the pool are the same object.
    /// </summary>
    property Text: AnsiString read FText;
    /// <summary>The pool this string was allocated from</summary>
    property Pool: TIdStrPool read FPool;
    /// <summary>
    /// How many callers hold this string; the pool removes it when the count drops to 0.
    /// </summary>
    property NumUsers: Integer read FNumUsers;
  end;

  /// <summary>
  ///   A pool of strings in which equal strings are stored once (idStrPool): <c>AllocString</c>
  ///   returns the string of the pool and counts a user, <c>FreeString</c> drops a user and
  ///   removes the string at zero. The pool owns its strings: a string must not be used after its
  ///   last user freed it.
  /// </summary>
  TIdStrPool = class
  private
    FCaseSensitive: Boolean;
    FPool: TObjectList<TIdPoolStr>;
    FPoolHash: TIdHashIndex;
    function GetString(const AIndex: Integer): TIdPoolStr;
    function Matches(const AIndex: Integer; const AText: AnsiString): Boolean;
  public
    /// <summary>
    /// Creates an empty, case-sensitive pool.
    /// </summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>
    /// Chooses whether AllocString treats strings that differ only by case as the same string.
    /// It should be set before the first string is allocated.
    /// </summary>
    procedure SetCaseSensitive(const ACaseSensitive: Boolean);
    /// <summary>
    /// Returns the number of distinct strings in the pool.
    /// </summary>
    function Num: Integer;
    /// <summary>
    /// Returns an estimate in bytes of the pool memory: the string list, the hash index and the characters.
    /// </summary>
    function Allocated: NativeInt;
    /// <summary>The string at an index of the pool</summary>
    property Strings[const AIndex: Integer]: TIdPoolStr read GetString; default;
    /// <summary>
    /// Returns the pooled string equal to AText, creating it if needed, and counts one more user
    /// (Port of idStrPool::AllocString).
    /// </summary>
    /// <param name="AText">The text to look up; case is ignored when the pool is not case sensitive.</param>
    function AllocString(const AText: AnsiString): TIdPoolStr;
    /// <summary>
    /// Drops one user of the string; when none are left the string is removed from the pool
    /// (Port of idStrPool::FreeString).
    /// </summary>
    /// <param name="APoolStr">A string returned by this pool; one from another pool or with no users raises EIdLibException.</param>
    procedure FreeString(const APoolStr: TIdPoolStr);
    /// <summary>A string of the same pool just gets another user; one of another pool is allocated here</summary>
    function CopyString(const APoolStr: TIdPoolStr): TIdPoolStr;
    /// <summary>
    /// Removes every string from the pool and frees them, whatever their user counts.
    /// Strings handed out earlier must not be used afterwards.
    /// </summary>
    procedure Clear;
  end;

implementation

uses
  System.SysUtils, DelphiDoom.IdLib.Core.Exceptions, DelphiDoom.IdLib.Text.Strings;

const
  SIdStrPoolCopyStringTheStringHasNoUsers = 'idStrPool::CopyString: the string has no users';
  SIdStrPoolFreeStringTheString = 'idStrPool::FreeString: the string is not in the pool';
  SIdStrPoolFreeStringTheStringIsFromAnotherPool = 'idStrPool::FreeString: the string is from another pool';
  SIdStrPoolFreeStringTheStringHasNoUsers = 'idStrPool::FreeString: the string has no users';

{ TIdStrPool }

constructor TIdStrPool.Create;
begin
  inherited Create;
  FCaseSensitive := True;
  FPool := TObjectList<TIdPoolStr>.Create(True);
  FPoolHash := TIdHashIndex.Create;
end;

destructor TIdStrPool.Destroy;
begin
  FPoolHash.Free;
  FPool.Free;
  inherited Destroy;
end;

procedure TIdStrPool.SetCaseSensitive(const ACaseSensitive: Boolean);
begin
  FCaseSensitive := ACaseSensitive;
end;

function TIdStrPool.Num: Integer;
begin
  Result := FPool.Count;
end;

function TIdStrPool.Allocated: NativeInt;
var
  LIndex: Integer;
begin
  Result := FPool.Count * SizeOf(Pointer) + FPoolHash.Allocated;
  for LIndex := 0 to FPool.Count - 1 do
    Inc(Result, Length(FPool[LIndex].FText));
end;

function TIdStrPool.GetString(const AIndex: Integer): TIdPoolStr;
begin
  Result := FPool[AIndex];
end;

function TIdStrPool.Matches(const AIndex: Integer; const AText: AnsiString): Boolean;
begin
  if FCaseSensitive then
    Result := TIdStrings.Cmp(FPool[AIndex].FText, AText) = 0
  else
    Result := TIdStrings.Icmp(FPool[AIndex].FText, AText) = 0;
end;

function TIdStrPool.AllocString(const AText: AnsiString): TIdPoolStr;
var
  LIndex, LHash: Integer;
begin
  LHash := FPoolHash.GenerateKey(AText, FCaseSensitive);
  LIndex := FPoolHash.First(LHash);
  while LIndex <> -1 do
  begin
    if Matches(LIndex, AText) then
    begin
      Inc(FPool[LIndex].FNumUsers);
      Exit(FPool[LIndex]);
    end;
    LIndex := FPoolHash.Next(LIndex);
  end;
  Result := TIdPoolStr.Create;
  Result.FText := AText;
  Result.FPool := Self;
  Result.FNumUsers := 1;
  FPoolHash.Add(LHash, FPool.Add(Result));
end;

procedure TIdStrPool.FreeString(const APoolStr: TIdPoolStr);
var
  LIndex, LHash: Integer;
begin
  if APoolStr.FNumUsers < 1 then
    raise EIdLibException.Create(SIdStrPoolFreeStringTheStringHasNoUsers);
  if APoolStr.FPool <> Self then
    raise EIdLibException.Create(SIdStrPoolFreeStringTheStringIsFromAnotherPool);
  Dec(APoolStr.FNumUsers);
  if APoolStr.FNumUsers <= 0 then
  begin
    LHash := FPoolHash.GenerateKey(APoolStr.FText, FCaseSensitive);
    LIndex := FPoolHash.First(LHash);
    while LIndex <> -1 do
    begin
      if Matches(LIndex, APoolStr.FText) then
        Break;
      LIndex := FPoolHash.Next(LIndex);
    end;
    if LIndex = -1 then
      raise EIdLibException.Create(SIdStrPoolFreeStringTheString);
    FPool.Delete(LIndex);
    FPoolHash.RemoveIndex(LHash, LIndex);
  end;
end;

function TIdStrPool.CopyString(const APoolStr: TIdPoolStr): TIdPoolStr;
begin
  if APoolStr.FNumUsers < 1 then
    raise EIdLibException.Create(SIdStrPoolCopyStringTheStringHasNoUsers);
  if APoolStr.FPool = Self then
  begin
    // the string is from this pool so just increase the user count
    Inc(APoolStr.FNumUsers);
    Result := APoolStr;
  end
  else
    // the string is from another pool so it needs to be re-allocated from this pool
    Result := AllocString(APoolStr.FText);
end;

procedure TIdStrPool.Clear;
var
  LIndex: Integer;
begin
  for LIndex := 0 to FPool.Count - 1 do
    FPool[LIndex].FNumUsers := 0;
  FPool.Clear;
  FPoolHash.FreeMemory;
end;

end.
