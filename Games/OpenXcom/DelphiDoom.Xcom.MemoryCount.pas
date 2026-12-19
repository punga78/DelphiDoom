{******************************************************************************}
{                                                                              }
{  DelphiDoom: Xcom32 - counts the blocks of memory that are still allocated   }
{                                                                              }
{  This program is free software; you can redistribute it and/or               }
{  modify it under the terms of the GNU General Public License                 }
{  as published by the Free Software Foundation; either version 2              }
{  of the License, or (at your option) any later version.                      }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Xcom.MemoryCount;

{$I DelphiDoom.Xcom.inc}

interface

type
  /// <summary>
  ///   Counts the blocks taken and given back through the memory manager from the moment it is installed
  ///   (Xcom32 -memstats): what is left after the game of a script was freed, compared between two scripts, is
  ///   what leaked. It only counts; the blocks go to the memory manager that was there
  /// </summary>
  TXcomMemoryCount = class
    strict private
      class var FInstalled: Boolean;
      class var FBlocks: Integer;
      class var FInner: TMemoryManagerEx;
      class function CountedGetMem(ASize: NativeInt): Pointer; static;
      class function CountedFreeMem(APointer: Pointer): Integer; static;
      class function CountedReallocMem(APointer: Pointer; ASize: NativeInt): Pointer; static;
      class function CountedAllocMem(ASize: NativeInt): Pointer; static;
  public
    /// <summary>Puts the counter in front of the memory manager (once; later calls do nothing)</summary>
    class procedure Install; static;
    /// <summary>Blocks taken and not given back since Install</summary>
    class function Blocks: Integer; static;
  end;

implementation

class function TXcomMemoryCount.CountedGetMem(ASize: NativeInt): Pointer;
begin
  Result := FInner.GetMem(ASize);
  if Assigned(Result) then
    AtomicIncrement(FBlocks);
end;

class function TXcomMemoryCount.CountedFreeMem(APointer: Pointer): Integer;
begin
  Result := FInner.FreeMem(APointer);
  AtomicDecrement(FBlocks);
end;

class function TXcomMemoryCount.CountedReallocMem(APointer: Pointer; ASize: NativeInt): Pointer;
begin
  Result := FInner.ReallocMem(APointer, ASize);
end;

class function TXcomMemoryCount.CountedAllocMem(ASize: NativeInt): Pointer;
begin
  Result := FInner.AllocMem(ASize);
  if Assigned(Result) then
    AtomicIncrement(FBlocks);
end;

class procedure TXcomMemoryCount.Install;
var
  LCounted: TMemoryManagerEx;
begin
  if FInstalled then
    Exit;
  FInstalled := True;
  GetMemoryManager(FInner);
  LCounted := FInner;
  LCounted.GetMem := CountedGetMem;
  LCounted.FreeMem := CountedFreeMem;
  LCounted.ReallocMem := CountedReallocMem;
  LCounted.AllocMem := CountedAllocMem;
  SetMemoryManager(LCounted);
end;

class function TXcomMemoryCount.Blocks: Integer;
begin
  Result := FBlocks;
end;

end.
