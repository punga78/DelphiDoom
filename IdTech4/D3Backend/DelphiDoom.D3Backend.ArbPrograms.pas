{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 backend - the ARB programs                               }
{                                                                              }
{  Port of renderer\draw_arb2.cpp (id Software, Doom 3, GPL v3): the table    }
{  progs[], R_LoadARBProgram, R_FindARBProgram, R_ReloadARBPrograms_f and      }
{  R_ARB2_Init.                                                                }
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
unit DelphiDoom.D3Backend.ArbPrograms;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  DelphiDoom.Logging.Intf,
  DelphiDoom.D3Backend.Programs.Types,
  DelphiDoom.D3Backend.GlDevice.Intf,
  DelphiDoom.D3Backend.ProgramSource.Intf,
  DelphiDoom.D3Backend.ConsolePrinter,
  DelphiDoom.D3Backend.ArbPrograms.Intf;

type
  /// <summary>
  ///   The table of the ARB programs: the 18 programs of the original first (test, interaction, bumpy environment,
  ///   ambient light, shadow, the R200 and NV20 vertex programs, environment, glass warp), then the programs that
  ///   FindProgram adds. The text of a file goes to GL as it is from the header (!!ARBvp1.0 or !!ARBfp1.0) to the first
  ///   END; what the console prints goes to the log, a line at a time
  /// </summary>
  TD3ArbPrograms = class(TInterfacedObject, ID3ArbPrograms)
  strict private
    FDevice: ID3GlDevice;
    FSource: ID3ProgramSource;
    FConsole: TD3ConsolePrinter;
    FConfig: TD3ProgramConfig;
    FPrograms: array[0..D3_MAX_GLPROGS - 1] of TD3ProgramEntry;
    FAllowArb2Path: Boolean;
    procedure AddBuiltIn(const AIndex: Integer; const ATarget, AIdent: Cardinal; const AName: AnsiString);
    function Submit(const AIndex: Integer; const AText: AnsiString): Boolean;
    class function TextOf(const AData: TArray<Byte>): AnsiString; static;
    class function StripFileExtension(const AName: AnsiString): AnsiString; static;
    class function SameNameIgnoringCase(const ALeft, ARight: AnsiString): Boolean; static;
  public
    /// <summary>
    ///   The table with the programs of the original, nothing loaded yet; EArgumentNilException if the device, the
    ///   source or the log is nil
    /// </summary>
    constructor Create(const ADevice: ID3GlDevice; const ASource: ID3ProgramSource; const ALog: ILog;
      const AConfig: TD3ProgramConfig);
    /// <summary>Gives what the console still has to the log</summary>
    destructor Destroy; override;
    /// <summary>
    ///   R_FindARBProgram; ED3BackendException for a target that is not a program target or a full table
    /// </summary>
    function FindProgram(const ATarget: Cardinal; const AProgram: AnsiString): Cardinal;
    /// <summary>R_LoadARBProgram; EArgumentOutOfRangeException out of the table</summary>
    procedure LoadProgram(const AIndex: Integer);
    /// <summary>R_ReloadARBPrograms_f</summary>
    procedure ReloadPrograms;
    /// <summary>R_ARB2_Init</summary>
    function InitArb2Path: Boolean;
    /// <summary>glConfig.allowARB2Path</summary>
    function AllowArb2Path: Boolean;
    /// <summary>The slots before the first without a name</summary>
    function Count: Integer;
    /// <summary>An entry of the table</summary>
    function Entry(const AIndex: Integer): TD3ProgramEntry;
    /// <summary>The piece of line the console still keeps, as a line of the log</summary>
    procedure FlushConsole;
    /// <summary>
    ///   A new glConfig (the context made or lost): the original reads the global at every call, the table keeps its
    ///   programs
    /// </summary>
    procedure SetConfig(const AConfig: TD3ProgramConfig);
  end;

implementation

uses
  System.SysUtils,
  System.AnsiStrings,
  DelphiDoom.D3Backend.Types,
  DelphiDoom.D3Backend.Shadow.Types;

resourcestring
  SArbProgramsDeviceNil = 'The ARB programs need a device';
  SArbProgramsSourceNil = 'The ARB programs need the files of the programs';
  SArbProgramsLogNil = 'The ARB programs need a log';
  SArbProgramsIndex = 'The program %d is not in the table (0..%d)';
  SArbProgramsTarget = 'R_LoadARBProgram: $%.4X is not a program target';
  // the text of common->Error in draw_arb2.cpp
  SArbProgramsFull = 'R_FindARBProgram: MAX_GLPROGS';

const
  // the texts of common->Printf in draw_arb2.cpp
  SPrintFileNotFound: AnsiString = ': File not found'#10;
  SPrintVertexNotAvailable: AnsiString = ': GL_VERTEX_PROGRAM_ARB not available'#10;
  SPrintFragmentNotAvailable: AnsiString = ': GL_FRAGMENT_PROGRAM_ARB not available'#10;
  SPrintHeaderNotFound: AnsiString = ': !!ARB not found'#10;
  SPrintEndNotFound: AnsiString = ': END not found'#10;
  SPrintErrorString: AnsiString = #10'GL_PROGRAM_ERROR_STRING_ARB: %s'#10;
  SPrintNegativePosition: AnsiString = 'GL_PROGRAM_ERROR_POSITION_ARB < 0 with error'#10;
  SPrintErrorAtEnd: AnsiString = 'error at end of program'#10;
  SPrintErrorAt: AnsiString = 'error at %d:'#10'%s';
  SPrintPositionWithoutError: AnsiString = #10'GL_PROGRAM_ERROR_POSITION_ARB != -1 without error'#10;
  SPrintReloadBegin: AnsiString = '----- R_ReloadARBPrograms -----'#10;
  SPrintReloadEnd: AnsiString = '-------------------------------'#10;
  SPrintArb2Begin: AnsiString = '---------- R_ARB2_Init ----------'#10;
  SPrintArb2NotAvailable: AnsiString = 'Not available.'#10;
  SPrintArb2Available: AnsiString = 'Available.'#10;
  SPrintArb2End: AnsiString = '---------------------------------'#10;
  SProgramFolder: AnsiString = 'glprogs/';
  SVertexHeader: AnsiString = '!!ARBvp';
  SFragmentHeader: AnsiString = '!!ARBfp';
  SProgramEnd: AnsiString = 'END';

{ TD3ArbPrograms }

constructor TD3ArbPrograms.Create(const ADevice: ID3GlDevice; const ASource: ID3ProgramSource; const ALog: ILog;
  const AConfig: TD3ProgramConfig);
begin
  inherited Create;
  if not Assigned(ADevice) then
    raise EArgumentNilException.Create(SArbProgramsDeviceNil);
  if not Assigned(ASource) then
    raise EArgumentNilException.Create(SArbProgramsSourceNil);
  if not Assigned(ALog) then
    raise EArgumentNilException.Create(SArbProgramsLogNil);
  FDevice := ADevice;
  FSource := ASource;
  FConsole := TD3ConsolePrinter.Create(ALog);
  FConfig := AConfig;
  // progs[] of draw_arb2.cpp, in its order: a single file can have both a vertex program and a fragment program
  AddBuiltIn(0, D3_GL_VERTEX_PROGRAM, D3_VPROG_TEST, 'test.vfp');
  AddBuiltIn(1, D3_GL_FRAGMENT_PROGRAM, D3_FPROG_TEST, 'test.vfp');
  AddBuiltIn(2, D3_GL_VERTEX_PROGRAM, D3_VPROG_INTERACTION, 'interaction.vfp');
  AddBuiltIn(3, D3_GL_FRAGMENT_PROGRAM, D3_FPROG_INTERACTION, 'interaction.vfp');
  AddBuiltIn(4, D3_GL_VERTEX_PROGRAM, D3_VPROG_BUMPY_ENVIRONMENT, 'bumpyEnvironment.vfp');
  AddBuiltIn(5, D3_GL_FRAGMENT_PROGRAM, D3_FPROG_BUMPY_ENVIRONMENT, 'bumpyEnvironment.vfp');
  AddBuiltIn(6, D3_GL_VERTEX_PROGRAM, D3_VPROG_AMBIENT, 'ambientLight.vfp');
  AddBuiltIn(7, D3_GL_FRAGMENT_PROGRAM, D3_FPROG_AMBIENT, 'ambientLight.vfp');
  AddBuiltIn(8, D3_GL_VERTEX_PROGRAM, D3_VPROG_STENCIL_SHADOW, 'shadow.vp');
  AddBuiltIn(9, D3_GL_VERTEX_PROGRAM, D3_VPROG_R200_INTERACTION, 'R200_interaction.vp');
  AddBuiltIn(10, D3_GL_VERTEX_PROGRAM, D3_VPROG_NV20_BUMP_AND_LIGHT, 'nv20_bumpAndLight.vp');
  AddBuiltIn(11, D3_GL_VERTEX_PROGRAM, D3_VPROG_NV20_DIFFUSE_COLOR, 'nv20_diffuseColor.vp');
  AddBuiltIn(12, D3_GL_VERTEX_PROGRAM, D3_VPROG_NV20_SPECULAR_COLOR, 'nv20_specularColor.vp');
  AddBuiltIn(13, D3_GL_VERTEX_PROGRAM, D3_VPROG_NV20_DIFFUSE_AND_SPECULAR_COLOR, 'nv20_diffuseAndSpecularColor.vp');
  AddBuiltIn(14, D3_GL_VERTEX_PROGRAM, D3_VPROG_ENVIRONMENT, 'environment.vfp');
  AddBuiltIn(15, D3_GL_FRAGMENT_PROGRAM, D3_FPROG_ENVIRONMENT, 'environment.vfp');
  AddBuiltIn(16, D3_GL_VERTEX_PROGRAM, D3_VPROG_GLASSWARP, 'arbVP_glasswarp.txt');
  AddBuiltIn(17, D3_GL_FRAGMENT_PROGRAM, D3_FPROG_GLASSWARP, 'arbFP_glasswarp.txt');
end;

destructor TD3ArbPrograms.Destroy;
begin
  FConsole.Free;
  inherited Destroy;
end;

procedure TD3ArbPrograms.AddBuiltIn(const AIndex: Integer; const ATarget, AIdent: Cardinal; const AName: AnsiString);
begin
  FPrograms[AIndex].Target := ATarget;
  FPrograms[AIndex].Ident := AIdent;
  FPrograms[AIndex].Name := AName;
end;

class function TD3ArbPrograms.TextOf(const AData: TArray<Byte>): AnsiString;
var
  LLength: Integer;
begin
  // ReadFile ends the buffer with a 0 and strcpy copies up to the first 0: a 0 in the file ends the program
  LLength := 0;
  while (LLength < Length(AData)) and (AData[LLength] <> 0) do
    Inc(LLength);
  SetLength(Result, LLength);
  if LLength > 0 then
    Move(AData[0], Result[1], LLength);
end;

class function TD3ArbPrograms.StripFileExtension(const AName: AnsiString): AnsiString;
var
  LIndex: Integer;
begin
  // idStr::StripFileExtension: from the last dot, wherever it is (a dot of a folder too)
  Result := AName;
  for LIndex := Length(Result) downto 1 do
    if Result[LIndex] = '.' then
    begin
      SetLength(Result, LIndex - 1);
      Exit;
    end;
end;

class function TD3ArbPrograms.SameNameIgnoringCase(const ALeft, ARight: AnsiString): Boolean;
var
  LIndex: Integer;
  LLeft, LRight: AnsiChar;
begin
  // idStr::Icmp is 0: only A..Z are folded
  if Length(ALeft) <> Length(ARight) then
    Exit(False);
  for LIndex := 1 to Length(ALeft) do
  begin
    LLeft := ALeft[LIndex];
    LRight := ARight[LIndex];
    if LLeft in ['A'..'Z'] then
      LLeft := AnsiChar(Ord(LLeft) + 32);
    if LRight in ['A'..'Z'] then
      LRight := AnsiChar(Ord(LRight) + 32);
    if LLeft <> LRight then
      Exit(False);
  end;
  Result := True;
end;

function TD3ArbPrograms.Submit(const AIndex: Integer; const AText: AnsiString): Boolean;
var
  LError: Cardinal;
  LPosition: Integer;
  LErrorText: AnsiString;
begin
  FDevice.BindProgram(FPrograms[AIndex].Target, FPrograms[AIndex].Ident);
  FDevice.GetError;
  FDevice.ProgramString(FPrograms[AIndex].Target, D3_GL_PROGRAM_FORMAT_ASCII, Length(AText), PAnsiChar(AText));
  LError := FDevice.GetError;
  LPosition := 0;
  FDevice.GetIntegerv(D3_GL_PROGRAM_ERROR_POSITION, @LPosition);
  if LError = D3_GL_INVALID_OPERATION then
  begin
    LErrorText := FDevice.GetString(D3_GL_PROGRAM_ERROR_STRING);
    FConsole.Print(System.AnsiStrings.Format(SPrintErrorString, [LErrorText]));
    if LPosition < 0 then
      FConsole.Print(SPrintNegativePosition)
    else if LPosition >= Length(AText) then
      FConsole.Print(SPrintErrorAtEnd)
    else
      FConsole.Print(System.AnsiStrings.Format(SPrintErrorAt, [LPosition, Copy(AText, LPosition + 1, MaxInt)]));
    Exit(False);
  end;
  if LPosition <> -1 then
  begin
    FConsole.Print(SPrintPositionWithoutError);
    Exit(False);
  end;
  Result := True;
end;

procedure TD3ArbPrograms.LoadProgram(const AIndex: Integer);
var
  LData: TBytes;
  LText: AnsiString;
  LHeader: AnsiString;
  LStart, LEnd: Integer;
begin
  if (AIndex < 0) or (AIndex >= D3_MAX_GLPROGS) then
    raise EArgumentOutOfRangeException.CreateFmt(SArbProgramsIndex, [AIndex, D3_MAX_GLPROGS - 1]);
  FConsole.Print(SProgramFolder + FPrograms[AIndex].Name);

  // load the program even if we don't support it, so fs_copyfiles can generate cross-platform data dumps
  if not FSource.ReadFile(SProgramFolder + FPrograms[AIndex].Name, LData) then
  begin
    FConsole.Print(SPrintFileNotFound);
    Exit;
  end;
  LText := TextOf(LData);
  // without a context the name stays on the line of the console (no line feed), as in the original
  if not FConfig.IsInitialized then
    Exit;

  if FPrograms[AIndex].Ident = 0 then
    FPrograms[AIndex].Ident := D3_PROG_USER + Cardinal(AIndex);

  // vertex and fragment programs can both be present in a single file: the header of the target is the start
  case FPrograms[AIndex].Target of
    D3_GL_VERTEX_PROGRAM:
      begin
        if not FConfig.VertexProgramAvailable then
        begin
          FConsole.Print(SPrintVertexNotAvailable);
          Exit;
        end;
        LHeader := SVertexHeader;
      end;
    D3_GL_FRAGMENT_PROGRAM:
      begin
        if not FConfig.FragmentProgramAvailable then
        begin
          FConsole.Print(SPrintFragmentNotAvailable);
          Exit;
        end;
        LHeader := SFragmentHeader;
      end;
  else
    // the original reads an uninitialized start: FindProgram never adds such a target
    raise ED3BackendException.CreateFmt(SArbProgramsTarget, [FPrograms[AIndex].Target]);
  end;
  LStart := System.AnsiStrings.PosEx(LHeader, LText, 1);
  if LStart = 0 then
  begin
    FConsole.Print(SPrintHeaderNotFound);
    Exit;
  end;
  LEnd := System.AnsiStrings.PosEx(SProgramEnd, LText, LStart);
  if LEnd = 0 then
  begin
    FConsole.Print(SPrintEndNotFound);
    Exit;
  end;
  // end[3] = 0: the text goes to GL up to the first END, the END included
  if Submit(AIndex, Copy(LText, LStart, LEnd + Length(SProgramEnd) - LStart)) then
    FConsole.Print(#10);
end;

function TD3ArbPrograms.FindProgram(const ATarget: Cardinal; const AProgram: AnsiString): Cardinal;
var
  LIndex: Integer;
  LStripped: AnsiString;
begin
  if (ATarget <> D3_GL_VERTEX_PROGRAM) and (ATarget <> D3_GL_FRAGMENT_PROGRAM) then
    raise ED3BackendException.CreateFmt(SArbProgramsTarget, [ATarget]);
  LStripped := StripFileExtension(AProgram);

  // see if it is already loaded
  LIndex := 0;
  while (LIndex < D3_MAX_GLPROGS) and (FPrograms[LIndex].Name <> '') do
  begin
    if (FPrograms[LIndex].Target = ATarget) and
      SameNameIgnoringCase(LStripped, StripFileExtension(FPrograms[LIndex].Name)) then
      Exit(FPrograms[LIndex].Ident);
    Inc(LIndex);
  end;
  if LIndex = D3_MAX_GLPROGS then
    raise ED3BackendException.Create(SArbProgramsFull);

  // add it to the list and load it (strncpy keeps 63 characters: a longer name never finds its entry again)
  FPrograms[LIndex].Ident := 0;
  FPrograms[LIndex].Target := ATarget;
  FPrograms[LIndex].Name := Copy(AProgram, 1, D3_PROGRAM_NAME_SIZE - 1);
  LoadProgram(LIndex);
  Result := FPrograms[LIndex].Ident;
end;

procedure TD3ArbPrograms.ReloadPrograms;
var
  LIndex: Integer;
begin
  FConsole.Print(SPrintReloadBegin);
  LIndex := 0;
  while (LIndex < D3_MAX_GLPROGS) and (FPrograms[LIndex].Name <> '') do
  begin
    LoadProgram(LIndex);
    Inc(LIndex);
  end;
  FConsole.Print(SPrintReloadEnd);
end;

function TD3ArbPrograms.InitArb2Path: Boolean;
begin
  FAllowArb2Path := False;
  FConsole.Print(SPrintArb2Begin);
  if not FConfig.VertexProgramAvailable or not FConfig.FragmentProgramAvailable then
  begin
    FConsole.Print(SPrintArb2NotAvailable);
    Exit(False);
  end;
  FConsole.Print(SPrintArb2Available);
  FConsole.Print(SPrintArb2End);
  FAllowArb2Path := True;
  Result := True;
end;

function TD3ArbPrograms.AllowArb2Path: Boolean;
begin
  Result := FAllowArb2Path;
end;

function TD3ArbPrograms.Count: Integer;
begin
  Result := 0;
  while (Result < D3_MAX_GLPROGS) and (FPrograms[Result].Name <> '') do
    Inc(Result);
end;

function TD3ArbPrograms.Entry(const AIndex: Integer): TD3ProgramEntry;
begin
  if (AIndex < 0) or (AIndex >= Count) then
    raise EArgumentOutOfRangeException.CreateFmt(SArbProgramsIndex, [AIndex, Count - 1]);
  Result := FPrograms[AIndex];
end;

procedure TD3ArbPrograms.FlushConsole;
begin
  FConsole.Flush;
end;

procedure TD3ArbPrograms.SetConfig(const AConfig: TD3ProgramConfig);
begin
  FConfig := AConfig;
end;

end.
