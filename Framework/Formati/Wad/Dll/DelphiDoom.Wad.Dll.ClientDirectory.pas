{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - a directory of the DLL seen as the library one    }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Dll.ClientDirectory;

interface

uses
  System.SysUtils, System.Generics.Collections, DelphiDoom.Wad.Intf, DelphiDoom.Wad.Dll.Intf;

type
  /// <summary>
  ///   IWadDirectory, IWadFinder and ILumpReader on top of an IWadDllDirectory. The sources
  ///   added to it must come from the same client (TWadDllClientSource)
  /// </summary>
  TWadDllClientDirectory = class(TInterfacedObject, IWadDirectory, IWadFinder, ILumpReader)
  private
    FDll: IWadDll;
    FDirectory: IWadDllDirectory;
    FSources: TList<IWadSource>;
    function DllSourceOf(const ASource: IWadSource): IWadDllSource;
  public
    /// <summary>
    /// Wraps a DLL directory and keeps a list of the sources added, so GetSource can return the
    /// client objects.
    /// </summary>
    constructor Create(const ADll: IWadDll; const ADirectory: IWadDllDirectory);
    destructor Destroy; override;

    { IWadDirectory }
    /// <summary>
    /// Asks the DLL for the total lump count.
    /// </summary>
    function GetCount: Integer;
    /// <summary>
    /// Asks the DLL for the number of sources.
    /// </summary>
    function GetSourceCount: Integer;
    /// <summary>
    /// Returns the client source object stored when the source was added.
    /// </summary>
    /// <remarks>Raises EWadException if the index does not exist.</remarks>
    function GetSource(AIndex: Integer): IWadSource;
    /// <summary>
    /// Adds the DLL source behind a client source and remembers the client object.
    /// </summary>
    /// <remarks>Raises EWadException if ASource is nil or was not made by the DLL client.</remarks>
    procedure AddSource(const ASource: IWadSource);
    /// <summary>
    /// Truncates the DLL directory and the list kept here.
    /// </summary>
    procedure Truncate(ASourceCount: Integer);
    /// <summary>
    /// Replaces the source in the DLL and in the kept list.
    /// </summary>
    /// <remarks>Raises EWadException for a nil or foreign source.</remarks>
    procedure ReplaceSource(AIndex: Integer; const ASource: IWadSource);
    /// <summary>
    /// Fetches the name with the two-step length and copy protocol.
    /// </summary>
    function LumpName(ALump: Integer): string;
    /// <summary>
    /// Reads the size from the DLL's lump info.
    /// </summary>
    function LumpSize(ALump: Integer): Integer;
    /// <summary>
    /// Reads the offset from the DLL's lump info.
    /// </summary>
    function LumpOffset(ALump: Integer): Integer;
    /// <summary>
    /// Reads the marker flags from the DLL's lump info.
    /// </summary>
    function LumpFlags(ALump: Integer): Cardinal;
    /// <summary>
    /// Reads the source index from the DLL's lump info.
    /// </summary>
    function LumpSourceIndex(ALump: Integer): Integer;

    { IWadFinder }
    /// <summary>
    /// Passes the name as UTF-8 to the DLL's search; -1 when not found.
    /// </summary>
    function CheckNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    /// Passes the name to the DLL's search for the first lump; -1 when not found.
    /// </summary>
    function CheckFirstNumForName(const AName: string): Integer;
    /// <summary>
    /// Passes the name and range to the DLL's search; -1 when not found.
    /// </summary>
    function CheckNumForNameInRange(const AName: string; AFirst, ALast: Integer): Integer;
    /// <summary>
    /// Calls CheckNumForName and turns -1 into an EWadException.
    /// </summary>
    function GetNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    /// Calls CheckFirstNumForName and turns -1 into an EWadException.
    /// </summary>
    function GetFirstNumForName(const AName: string): Integer;

    { ILumpReader }
    /// <summary>
    /// Allocates an array of the lump size and reads the lump into it.
    /// </summary>
    function ReadLump(ALump: Integer): TBytes;
    /// <summary>
    /// Asks the DLL to copy the lump into ADestination, sized to the lump size.
    /// </summary>
    procedure ReadLumpInto(ALump: Integer; ADestination: Pointer);
    /// <summary>
    /// Reads the lump and returns it as a string with one character per byte.
    /// </summary>
    function TextLump(ALump: Integer): string;
  end;

implementation

uses
  DelphiDoom.Wad.Types, DelphiDoom.Wad.Dll.ClientCheck, DelphiDoom.Wad.Dll.ClientSource;

const
  SLumpNotFound = 'Lump "%s" not found';
  SSourceDoesNotExistThere = 'Source %d does not exist (there are %d)';
  STheSourceWasNotMadeByTheWAD = 'The source was not made by the WAD DLL client';
  STheSourceIsNil = 'The source is nil';

{ TWadDllClientDirectory }

constructor TWadDllClientDirectory.Create(const ADll: IWadDll; const ADirectory: IWadDllDirectory);
begin
  inherited Create;
  FDll := ADll;
  FDirectory := ADirectory;
  FSources := TList<IWadSource>.Create;
end;

destructor TWadDllClientDirectory.Destroy;
begin
  FSources.Free;
  inherited Destroy;
end;

function TWadDllClientDirectory.DllSourceOf(const ASource: IWadSource): IWadDllSource;
begin
  if not Assigned(ASource) then
    raise EWadException.Create(STheSourceIsNil);
  if not (ASource is TWadDllClientSource) then
    raise EWadException.Create(STheSourceWasNotMadeByTheWAD);
  Result := (ASource as TWadDllClientSource).DllSource;
end;

function TWadDllClientDirectory.GetCount: Integer;
begin
  Result := FDirectory.GetCount;
end;

function TWadDllClientDirectory.GetSourceCount: Integer;
begin
  Result := FDirectory.GetSourceCount;
end;

function TWadDllClientDirectory.GetSource(AIndex: Integer): IWadSource;
begin
  if (AIndex < 0) or (AIndex >= FSources.Count) then
    raise EWadException.CreateFmt(SSourceDoesNotExistThere, [AIndex, FSources.Count]);
  Result := FSources[AIndex];
end;

procedure TWadDllClientDirectory.AddSource(const ASource: IWadSource);
begin
  TWadDllClientCheck.Check(FDll, FDirectory.AddSource(DllSourceOf(ASource)));
  FSources.Add(ASource);
end;

procedure TWadDllClientDirectory.Truncate(ASourceCount: Integer);
begin
  TWadDllClientCheck.Check(FDll, FDirectory.Truncate(ASourceCount));
  while FSources.Count > ASourceCount do
    FSources.Delete(FSources.Count - 1);
end;

procedure TWadDllClientDirectory.ReplaceSource(AIndex: Integer; const ASource: IWadSource);
begin
  TWadDllClientCheck.Check(FDll, FDirectory.ReplaceSource(AIndex, DllSourceOf(ASource)));
  FSources[AIndex] := ASource;
end;

function TWadDllClientDirectory.LumpName(ALump: Integer): string;
begin
  Result := TWadDllClientCheck.Text(FDll,
    function(ABuffer: PAnsiChar; ABufferSize: Cardinal; out ALength: Cardinal): Integer
    begin
      Result := FDirectory.GetLumpName(ALump, ABuffer, ABufferSize, ALength);
    end);
end;

function TWadDllClientDirectory.LumpSize(ALump: Integer): Integer;
var
  LOffset, LSourceIndex: Integer;
  LFlags: Cardinal;
begin
  TWadDllClientCheck.Check(FDll, FDirectory.GetLumpInfo(ALump, LOffset, Result, LFlags, LSourceIndex));
end;

function TWadDllClientDirectory.LumpOffset(ALump: Integer): Integer;
var
  LSize, LSourceIndex: Integer;
  LFlags: Cardinal;
begin
  TWadDllClientCheck.Check(FDll, FDirectory.GetLumpInfo(ALump, Result, LSize, LFlags, LSourceIndex));
end;

function TWadDllClientDirectory.LumpFlags(ALump: Integer): Cardinal;
var
  LOffset, LSize, LSourceIndex: Integer;
begin
  TWadDllClientCheck.Check(FDll, FDirectory.GetLumpInfo(ALump, LOffset, LSize, Result, LSourceIndex));
end;

function TWadDllClientDirectory.LumpSourceIndex(ALump: Integer): Integer;
var
  LOffset, LSize: Integer;
  LFlags: Cardinal;
begin
  TWadDllClientCheck.Check(FDll, FDirectory.GetLumpInfo(ALump, LOffset, LSize, LFlags, Result));
end;

function TWadDllClientDirectory.CheckNumForName(const AName: string; AFlags: Cardinal): Integer;
var
  LName: UTF8String;
begin
  LName := UTF8String(AName);
  TWadDllClientCheck.Check(FDll, FDirectory.CheckNumForName(PAnsiChar(LName), AFlags, Result));
end;

function TWadDllClientDirectory.CheckFirstNumForName(const AName: string): Integer;
var
  LName: UTF8String;
begin
  LName := UTF8String(AName);
  TWadDllClientCheck.Check(FDll, FDirectory.CheckFirstNumForName(PAnsiChar(LName), Result));
end;

function TWadDllClientDirectory.CheckNumForNameInRange(const AName: string; AFirst,
  ALast: Integer): Integer;
var
  LName: UTF8String;
begin
  LName := UTF8String(AName);
  TWadDllClientCheck.Check(FDll, FDirectory.CheckNumForNameInRange(PAnsiChar(LName), AFirst, ALast, Result));
end;

function TWadDllClientDirectory.GetNumForName(const AName: string; AFlags: Cardinal): Integer;
begin
  Result := CheckNumForName(AName, AFlags);
  if Result = -1 then
    raise EWadException.CreateFmt(SLumpNotFound, [AName]);
end;

function TWadDllClientDirectory.GetFirstNumForName(const AName: string): Integer;
begin
  Result := CheckFirstNumForName(AName);
  if Result = -1 then
    raise EWadException.CreateFmt(SLumpNotFound, [AName]);
end;

function TWadDllClientDirectory.ReadLump(ALump: Integer): TBytes;
begin
  SetLength(Result, LumpSize(ALump));
  if Length(Result) > 0 then
    ReadLumpInto(ALump, @Result[0]);
end;

procedure TWadDllClientDirectory.ReadLumpInto(ALump: Integer; ADestination: Pointer);
begin
  TWadDllClientCheck.Check(FDll, FDirectory.ReadLump(ALump, ADestination, Cardinal(LumpSize(ALump))));
end;

function TWadDllClientDirectory.TextLump(ALump: Integer): string;
var
  LBytes: TBytes;
  LIndex: Integer;
begin
  LBytes := ReadLump(ALump);
  SetLength(Result, Length(LBytes));
  for LIndex := 0 to High(LBytes) do
    Result[LIndex + 1] := Char(LBytes[LIndex]);
end;

end.
