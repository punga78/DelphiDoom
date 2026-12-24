{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL - what RE_RegisterFont asks   }
{  of the renderer                                                             }
{                                                                              }
{  ri.FS_ReadFile, RE_RegisterShaderNoMip and ri.Printf for the font registry  }
{  of IdTech4\Gui. Written for the repository (licence GPL v2 or later).       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Font.Assets;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Logging.Intf, DelphiDoom.IdLib.IdLibFileData, DelphiDoom.IdLib.IdLibFileSystem.Intf,
  DelphiDoom.Gui.Intf, DelphiDoom.Q3Render.Intf;

type
  /// <summary>RE_RegisterShaderNoMip of the renderer a module calls: the handle the module gets</summary>
  TQ3FontShaderRegistration = reference to function(const AName: AnsiString): Integer;

  /// <summary>
  ///   The files of the renderer, the shader registration of the module and the log, as TGuiFontRegistry wants them.
  ///   The font registry reads and registers shaders only: a model or a sound is never asked for
  /// </summary>
  TQ3FontAssets = class(TInterfacedObject, IIdLibFileSystem, IGuiAssetRegistry, IGuiLog)
  strict private
    FFiles: IQ3RenderFiles;
    FRegisterShaderNoMip: TQ3FontShaderRegistration;
    FLog: ILog;
  public
    /// <summary>
    ///   ARegisterShaderNoMip is RE_RegisterShaderNoMip of the renderer the module calls (its handles are written in
    ///   the glyphs); ALog may be nil. Raises EArgumentNilException when AFiles or ARegisterShaderNoMip is nil
    /// </summary>
    constructor Create(const AFiles: IQ3RenderFiles; const ARegisterShaderNoMip: TQ3FontShaderRegistration;
      const ALog: ILog);
    /// <summary>ri.FS_ReadFile; an operating system path is never read</summary>
    function TryReadFile(const AName: AnsiString; const AIsOsPath: Boolean; out AFile: TIdLibFileData): Boolean;
    /// <summary>The renderer writes no file: always False</summary>
    function WriteFile(const AName: AnsiString; const AData: TBytes): Boolean;
    /// <summary>RE_RegisterShaderNoMip of the renderer of the module</summary>
    function RegisterShader(const AName: AnsiString): Integer;
    /// <summary>Not asked by the fonts: 0</summary>
    function RegisterModel(const AName: AnsiString): Integer;
    /// <summary>Not asked by the fonts: 0</summary>
    function RegisterSound(const AName: AnsiString; const ACompressed: Boolean): Integer;
    /// <summary>Not asked by the fonts: a line of the log</summary>
    procedure Error(const AFileName: AnsiString; const ALine: Integer; const AText: string);
    /// <summary>Not asked by the fonts: a line of the log</summary>
    procedure Warning(const AFileName: AnsiString; const ALine: Integer; const AText: string);
    /// <summary>ri.Printf(PRINT_ALL, ...) of RE_RegisterFont</summary>
    procedure Info(const AText: string);
  end;

implementation

const
  SSourceLine = '%s, line %d: %s';

constructor TQ3FontAssets.Create(const AFiles: IQ3RenderFiles; const ARegisterShaderNoMip: TQ3FontShaderRegistration;
  const ALog: ILog);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  if not Assigned(ARegisterShaderNoMip) then
    raise EArgumentNilException.Create('ARegisterShaderNoMip');
  FFiles := AFiles;
  FRegisterShaderNoMip := ARegisterShaderNoMip;
  FLog := ALog;
end;

function TQ3FontAssets.TryReadFile(const AName: AnsiString; const AIsOsPath: Boolean;
  out AFile: TIdLibFileData): Boolean;
begin
  AFile := Default(TIdLibFileData);
  if AIsOsPath then
    Exit(False);
  Result := FFiles.ReadFile(AName, AFile.Data);
  if Result then
    AFile.FullPath := AName;
end;

function TQ3FontAssets.WriteFile(const AName: AnsiString; const AData: TBytes): Boolean;
begin
  Result := False;
end;

function TQ3FontAssets.RegisterShader(const AName: AnsiString): Integer;
begin
  Result := FRegisterShaderNoMip(AName);
end;

function TQ3FontAssets.RegisterModel(const AName: AnsiString): Integer;
begin
  Result := 0;
end;

function TQ3FontAssets.RegisterSound(const AName: AnsiString; const ACompressed: Boolean): Integer;
begin
  Result := 0;
end;

procedure TQ3FontAssets.Error(const AFileName: AnsiString; const ALine: Integer; const AText: string);
begin
  if Assigned(FLog) then
    FLog.Error(Format(SSourceLine, [string(AFileName), ALine, AText]));
end;

procedure TQ3FontAssets.Warning(const AFileName: AnsiString; const ALine: Integer; const AText: string);
begin
  if Assigned(FLog) then
    FLog.Warning(Format(SSourceLine, [string(AFileName), ALine, AText]));
end;

procedure TQ3FontAssets.Info(const AText: string);
begin
  if Assigned(FLog) then
    FLog.Info(AText);
end;

end.
