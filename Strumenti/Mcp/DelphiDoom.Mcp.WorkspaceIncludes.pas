{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - the files a script includes, from the workspace    }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.WorkspaceIncludes;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Mcp.Workspace.Intf,
  DelphiDoom.Mcp.ScriptIncludes.Intf;

type
  /// <summary>
  ///   IMcpScriptIncludes over the workspace: a name is looked for in the folders given, in order
  ///   (the folder of the script first), and each path passes through IMcpWorkspace.ResolveForRead,
  ///   so an include can not read outside the workspace and the read-only folders
  /// </summary>
  TMcpWorkspaceIncludes = class(TInterfacedObject, IMcpScriptIncludes)
  strict private
    FWorkspace: IMcpWorkspace;
    FFolders: TArray<string>;
    FMaximumBytes: Integer;
  public
    /// <summary>
    ///   AFolders are paths as the client gives them (relative to the workspace or full); a file
    ///   longer than AMaximumBytes is not read
    /// </summary>
    /// <exception cref="EArgumentNilException">AWorkspace is nil</exception>
    constructor Create(const AWorkspace: IMcpWorkspace; const AFolders: TArray<string>; AMaximumBytes: Integer);
    /// <summary>The first file AName of the folders; false when none is there or allowed</summary>
    function TryLoad(const AName: string; out AText: TBytes): Boolean;
  end;

implementation

uses
  System.IOUtils,
  DelphiDoom.Mcp.Types;

{ TMcpWorkspaceIncludes }

constructor TMcpWorkspaceIncludes.Create(const AWorkspace: IMcpWorkspace; const AFolders: TArray<string>;
  AMaximumBytes: Integer);
begin
  inherited Create;
  if not Assigned(AWorkspace) then
    raise EArgumentNilException.Create('AWorkspace');
  FWorkspace := AWorkspace;
  FFolders := Copy(AFolders);
  FMaximumBytes := AMaximumBytes;
end;

function TMcpWorkspaceIncludes.TryLoad(const AName: string; out AText: TBytes): Boolean;
var
  LFolder: string;
  LPath: string;
  LFullPath: string;
begin
  AText := nil;
  if Trim(AName) = '' then
    Exit(False);
  for LFolder in FFolders do
  begin
    // an empty folder is the root of the workspace
    if LFolder = '' then
      LPath := AName
    else
      LPath := IncludeTrailingPathDelimiter(LFolder) + AName;
    try
      LFullPath := FWorkspace.ResolveForRead(LPath);
    except
      // a name the workspace refuses is a file that is not there for the compiler
      on EMcpPathException do
        Continue;
    end;
    if TFile.Exists(LFullPath) and (TFile.GetSize(LFullPath) <= FMaximumBytes) then
    begin
      AText := TFile.ReadAllBytes(LFullPath);
      Exit(True);
    end;
  end;
  Result := False;
end;

end.
