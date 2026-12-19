{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 game library - a memory manager that        }
{  poisons the freed instances of one class                                    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Game.FreedInstancePoison;

{$I DelphiDoom.D3Game.inc}

interface

type
  /// <summary>
  ///   While it is on, the memory manager of the program fills an instance of exactly that class with $80 when the
  ///   instance is freed, then frees it. A use of the instance after <c>Free</c> (for example the release of an
  ///   interface through its interface table) then reads a bad pointer and raises an access violation, instead of
  ///   reading the old values that the normal memory manager leaves in the block.
  /// </summary>
  /// <remarks>The memory manager is process wide: call Stop in a finally; one class at a time.</remarks>
  TD3FreedInstancePoison = class sealed
  strict private
    class var FPrevious: TMemoryManagerEx;
    class var FClass: TClass;
    class var FActive: Boolean;
    class function PoisonFreeMem(APointer: Pointer): Integer; static;
  public
    /// <summary>Poisons the instances of that class freed from now on</summary>
    class procedure Start(const AClass: TClass); static;
    /// <summary>Gives the memory manager back; nothing if it is not on</summary>
    class procedure Stop; static;
  end;

implementation

uses
  System.SysUtils;

const
  SAlreadyActive = 'The poison of the freed instances is already on';
  D3_POISON_BYTE = $80;

class function TD3FreedInstancePoison.PoisonFreeMem(APointer: Pointer): Integer;
begin
  // every block of the memory manager holds at least a pointer: the first one of an instance is its class
  if Assigned(APointer) and Assigned(FClass) and (PPointer(APointer)^ = Pointer(FClass)) then
    FillChar(APointer^, FClass.InstanceSize, D3_POISON_BYTE);
  Result := FPrevious.FreeMem(APointer);
end;

class procedure TD3FreedInstancePoison.Start(const AClass: TClass);
var
  LManager: TMemoryManagerEx;
begin
  if not Assigned(AClass) then
    raise EArgumentNilException.Create('AClass');
  if FActive then
    raise EInvalidOpException.Create(SAlreadyActive);
  GetMemoryManager(FPrevious);
  FClass := AClass;
  LManager := FPrevious;
  LManager.FreeMem := PoisonFreeMem;
  SetMemoryManager(LManager);
  FActive := True;
end;

class procedure TD3FreedInstancePoison.Stop;
begin
  if not FActive then
    Exit;
  SetMemoryManager(FPrevious);
  FClass := nil;
  FActive := False;
end;

end.
