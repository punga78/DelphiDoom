{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - the language of the guis              }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.GuiLanguage;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.IdLib.Core.Intf, DelphiDoom.IdLib.IdLibFileSystem.Intf, DelphiDoom.Scanner.IdLangDict,
  DelphiDoom.Gui.Regs.Intf;

const
  /// <summary>
  ///   The dictionary of sys_lang english (idCommonLocal::InitLanguageDict reads strings/english*.lang)
  /// </summary>
  D3_GUI_LANGUAGE_FILE = 'strings/english.lang';

type
  /// <summary>
  ///   common->GetLanguageDict() for the guis: the #str_ texts of strings/english.lang (the engine of the program has
  ///   no dictionary of its own: only the guis of the summary read it). Without the file every text stays as it is
  /// </summary>
  TD3GuiLanguage = class(TInterfacedObject, IGuiLanguage)
  strict private
    FDictionary: TIdLangDict;
    FLoaded: Boolean;
  public
    /// <summary>Reads the dictionary from the file system; ALog (may be nil) receives the warnings</summary>
    constructor Create(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog);
    /// <summary>Frees the dictionary</summary>
    destructor Destroy; override;
    /// <summary>idLangDict::GetString: the text of a #str_ id, any other text as it is</summary>
    function GetString(const AText: AnsiString): AnsiString;
    /// <summary>The dictionary file was read</summary>
    property Loaded: Boolean read FLoaded;
  end;

implementation

{ TD3GuiLanguage }

constructor TD3GuiLanguage.Create(const AFiles: IIdLibFileSystem; const ALog: IIdLibLog);
begin
  inherited Create;
  FDictionary := TIdLangDict.Create(ALog, AFiles);
  FLoaded := FDictionary.Load(D3_GUI_LANGUAGE_FILE);
end;

destructor TD3GuiLanguage.Destroy;
begin
  FDictionary.Free;
  inherited Destroy;
end;

function TD3GuiLanguage.GetString(const AText: AnsiString): AnsiString;
begin
  Result := FDictionary.GetString(AText);
end;

end.
