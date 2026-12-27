{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - base of the tools over the WAD library             }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.Tools.WadToolBase;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  System.JSON,
  DelphiDoom.Wad.Types,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Types,
  DelphiDoom.Mcp.Tool.Intf,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.WadLibrary.Intf;

type
  /// <summary>
  ///   What the WAD tools share: the workspace that checks the paths, the WAD library, and the
  ///   way a result becomes text. A tool gives its name, description, schema and Run
  /// </summary>
  TMcpWadToolBase = class abstract(TInterfacedObject, IMcpTool)
  strict private
    FWorkspace: IMcpWorkspace;
    FLibrary: IMcpWadLibrary;
  strict protected
    /// <summary>The result of the tool as a new JSON object, owned by the caller</summary>
    function Run(const AArguments: TJSONObject): TJSONObject; virtual; abstract;
    /// <summary>Opens the WAD of the argument "path" for reading; AFullPath is its checked path</summary>
    function OpenForRead(const AArguments: TJSONObject; out AFullPath: string): IWadSource;
    /// <summary>The name of a WAD kind as in the header: IWAD, PWAD, DWAD</summary>
    class function KindName(AKind: TWadKind): string; static;
    /// <summary>The identification in the first 4 bytes of a file (PWAD when it is neither IWAD nor DWAD)</summary>
    class function HeaderKind(const AFullPath: string): TWadKind; static;
    /// <summary>
    ///   A builder with all the lumps of the WAD AFullPath (already checked for writing) and its
    ///   identification; the file is closed when this returns, so that the builder can write it
    ///   again. EMcpToolException when the file is not a WAD
    /// </summary>
    function LoadForChange(const AFullPath: string): IWadBuilder;
    /// <summary>
    ///   The lump of ABuilder the arguments name: "index", or else the last lump called "name".
    ///   EMcpToolException when neither is given or the lump is not there
    /// </summary>
    class function SelectLump(const ABuilder: IWadBuilder; const AArguments: TJSONObject): Integer; static;
    /// <summary>The workspace</summary>
    property Workspace: IMcpWorkspace read FWorkspace;
    /// <summary>The WAD library</summary>
    property WadLibrary: IMcpWadLibrary read FLibrary;
  public
    /// <summary>AWorkspace checks every path, ALibrary opens and makes the WADs</summary>
    constructor Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary);
    /// <summary>Name of the tool</summary>
    function GetName: string; virtual; abstract;
    /// <summary>Description of the tool</summary>
    function GetDescription: string; virtual; abstract;
    /// <summary>JSON Schema of the arguments</summary>
    function GetInputSchema: string; virtual; abstract;
    /// <summary>Runs the tool and gives its result as compact JSON</summary>
    function Execute(const AArguments: TJSONObject): string;
  end;

implementation

uses
  System.Classes,
  DelphiDoom.Mcp.Arguments;

const
  ARGUMENT_PATH = 'path';

resourcestring
  SNoDependency = 'A WAD tool needs a workspace and a WAD library';
  SNotWad = 'The file "%s" is not a WAD';
  SNoSelection = 'Give "index" or "name" of the lump';
  SBadLumpIndex = 'The WAD has %d lumps: index must be from 0 to %d';
  SNoLumpNamed = 'The WAD has no lump "%s"';

{ TMcpWadToolBase }

constructor TMcpWadToolBase.Create(const AWorkspace: IMcpWorkspace; const ALibrary: IMcpWadLibrary);
begin
  inherited Create;
  if not Assigned(AWorkspace) or not Assigned(ALibrary) then
    raise EMcpException.Create(SNoDependency);
  FWorkspace := AWorkspace;
  FLibrary := ALibrary;
end;

function TMcpWadToolBase.OpenForRead(const AArguments: TJSONObject; out AFullPath: string): IWadSource;
begin
  AFullPath := FWorkspace.ResolveForRead(TMcpArguments.RequireString(AArguments, ARGUMENT_PATH));
  Result := FLibrary.Open(AFullPath);
end;

class function TMcpWadToolBase.KindName(AKind: TWadKind): string;
begin
  case AKind of
    TWadKind.IWad:
      Result := 'IWAD';
    TWadKind.DWad:
      Result := 'DWAD';
  else
    Result := 'PWAD';
  end;
end;

class function TMcpWadToolBase.HeaderKind(const AFullPath: string): TWadKind;
var
  LStream: TFileStream;
  LId: Integer;
begin
  LId := 0;
  LStream := TFileStream.Create(AFullPath, fmOpenRead or fmShareDenyWrite);
  try
    if LStream.Size >= SizeOf(LId) then
      LStream.ReadBuffer(LId, SizeOf(LId));
  finally
    LStream.Free;
  end;
  // the identification is kept: a changed IWAD stays an IWAD
  if LId = WAD_ID_IWAD then
    Result := TWadKind.IWad
  else if LId = WAD_ID_DWAD then
    Result := TWadKind.DWad
  else
    Result := TWadKind.PWad;
end;

function TMcpWadToolBase.LoadForChange(const AFullPath: string): IWadBuilder;
var
  LSource: IWadSource;
begin
  LSource := FLibrary.Open(AFullPath);
  if LSource.Kind <> TWadSourceKind.Wad then
    raise EMcpToolException.CreateFmt(SNotWad, [FWorkspace.DisplayPath(AFullPath)]);
  Result := FLibrary.CreateBuilder(HeaderKind(AFullPath));
  // the source keeps the file open (share deny write): it is a local, released when this returns,
  // before the caller writes the file
  Result.LoadFrom(LSource);
end;

class function TMcpWadToolBase.SelectLump(const ABuilder: IWadBuilder; const AArguments: TJSONObject): Integer;
var
  LName: string;
begin
  if TMcpArguments.Has(AArguments, 'index') then
  begin
    Result := TMcpArguments.OptionalInteger(AArguments, 'index', 0, 0, MaxInt);
    if Result >= ABuilder.Count then
      raise EMcpToolException.CreateFmt(SBadLumpIndex, [ABuilder.Count, ABuilder.Count - 1]);
    Exit;
  end;
  if not TMcpArguments.Has(AArguments, 'name') then
    raise EMcpToolException.Create(SNoSelection);
  LName := TMcpArguments.RequireString(AArguments, 'name');
  Result := ABuilder.Count - 1;
  while (Result >= 0) and not SameText(ABuilder.LumpNames[Result], LName) do
    Dec(Result);
  if Result < 0 then
    raise EMcpToolException.CreateFmt(SNoLumpNamed, [LName]);
end;

function TMcpWadToolBase.Execute(const AArguments: TJSONObject): string;
var
  LResult: TJSONObject;
begin
  LResult := Run(AArguments);
  try
    Result := LResult.ToJSON;
  finally
    LResult.Free;
  end;
end;

end.
