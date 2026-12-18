{******************************************************************************}
{                                                                              }
{  DelphiDoom: Gui library - the display of the menus, without the drawing     }
{                                                                              }
{  The set of the classes that port the stack of the open menus, the focus,    }
{  the pointer and the keys of ui_shared.c (Quake III Arena, id Software, GPL  }
{  v2 or later), made and wired together. Based on the Quake III Arena GPL     }
{  Source Code (id Software).                                                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Gui.Display;

interface

uses
  DelphiDoom.Gui.Intf, DelphiDoom.Gui.MenuSet, DelphiDoom.Gui.ScriptRunner, DelphiDoom.Gui.Display.Intf,
  DelphiDoom.Gui.Display.State, DelphiDoom.Gui.Display.ListBox, DelphiDoom.Gui.Display.Slider,
  DelphiDoom.Gui.Display.CvarItems, DelphiDoom.Gui.Display.Stack, DelphiDoom.Gui.Display.Pointer,
  DelphiDoom.Gui.Display.TextField, DelphiDoom.Gui.Display.ItemKeys, DelphiDoom.Gui.Display.MenuKeys;

type
  /// <summary>
  ///   What a host needs to run the menus of Team Arena without drawing them: the open menus
  ///   (<c>Menus_OpenByName</c>, <c>Menus_CloseAll</c> ...), the focus, the pointer
  ///   (<c>Display_MouseMove</c>) and the keys (<c>Display_HandleKey</c>). The menu set, the script runner and
  ///   the hosts are the caller's; the parts are the display's. The commands <c>open</c>, <c>close</c> and
  ///   <c>conditionalopen</c> of a script reach <c>IGuiScriptHost</c>: its implementation calls
  ///   <c>Stack.OpenByName</c> and <c>Stack.CloseByName</c>.
  /// </summary>
  TGuiDisplay = class
  strict private
    FState: TGuiDisplayState;
    FListBoxes: TGuiListBoxLogic;
    FSliders: TGuiSliderLogic;
    FCvarItems: TGuiCvarItems;
    FStack: TGuiMenuStack;
    FPointer: TGuiPointer;
    FTextFields: TGuiTextFieldKeys;
    FItemKeys: TGuiItemKeys;
    FMenuKeys: TGuiMenuKeys;
  public
    /// <summary>The script and media hosts may be nil: the commands that need them then do nothing</summary>
    constructor Create(const AMenus: TGuiMenuSet; const ARunner: TGuiScriptRunner; const AInput: IGuiInputHost;
      const AScript: IGuiScriptHost; const AMedia: IGuiMediaHost);
    destructor Destroy; override;
    /// <summary>
    ///   The state shared by all the parts of the display (menus, script runner, hosts and the former
    ///   <c>static</c> variables of ui_shared.c); owned by the display.
    /// </summary>
    property State: TGuiDisplayState read FState;
    /// <summary>The scrolling, selection and mouse logic of list box items.</summary>
    property ListBoxes: TGuiListBoxLogic read FListBoxes;
    /// <summary>The thumb and drag logic of slider items.</summary>
    property Sliders: TGuiSliderLogic read FSliders;
    /// <summary>The yes/no and multi items and the cvar tests that enable or show an item.</summary>
    property CvarItems: TGuiCvarItems read FCvarItems;
    /// <summary>
    ///   The visibility, focus and open-menu stack of the menus; its <c>OpenByName</c> and <c>CloseByName</c>
    ///   are what the script commands <c>open</c> and <c>close</c> must reach.
    /// </summary>
    property Stack: TGuiMenuStack read FStack;
    /// <summary>
    ///   The mouse movement logic: focus changes, captures and the hover of items (<c>Display_MouseMove</c>).
    /// </summary>
    property Pointer: TGuiPointer read FPointer;
    /// <summary>The key handling of a focused item (list box, slider, yes/no, multi, edit).</summary>
    property ItemKeys: TGuiItemKeys read FItemKeys;
    /// <summary>The key handling of the menus as a whole, the entry point of <c>Display_HandleKey</c>.</summary>
    property MenuKeys: TGuiMenuKeys read FMenuKeys;
  end;

implementation

constructor TGuiDisplay.Create(const AMenus: TGuiMenuSet; const ARunner: TGuiScriptRunner;
  const AInput: IGuiInputHost; const AScript: IGuiScriptHost; const AMedia: IGuiMediaHost);
begin
  inherited Create;
  FState := TGuiDisplayState.Create(AMenus, ARunner, AInput, AScript, AMedia);
  FListBoxes := TGuiListBoxLogic.Create(FState);
  FSliders := TGuiSliderLogic.Create(FState);
  FCvarItems := TGuiCvarItems.Create(FState);
  FStack := TGuiMenuStack.Create(FState);
  FPointer := TGuiPointer.Create(FState, FListBoxes, FCvarItems, FStack);
  FTextFields := TGuiTextFieldKeys.Create(FState, FPointer);
  FItemKeys := TGuiItemKeys.Create(FState, FListBoxes, FSliders, FCvarItems);
  FMenuKeys := TGuiMenuKeys.Create(FState, FStack, FPointer, FItemKeys, FTextFields);
end;

destructor TGuiDisplay.Destroy;
begin
  FMenuKeys.Free;
  FItemKeys.Free;
  FTextFields.Free;
  FPointer.Free;
  FStack.Free;
  FCvarItems.Free;
  FSliders.Free;
  FListBoxes.Free;
  FState.Free;
  inherited Destroy;
end;

end.
