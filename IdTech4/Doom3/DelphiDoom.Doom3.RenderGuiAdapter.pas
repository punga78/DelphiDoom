{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 headless program - a gui as the renderer sees it         }
{                                                                              }
{  Written for this repository; licensed under the GNU General Public License, }
{  version 2 or later.                                                         }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Doom3.RenderGuiAdapter;

{$I DelphiDoom.Doom3.inc}

interface

uses
  DelphiDoom.Gui.UserInterface, DelphiDoom.D3Render.RenderGui.Intf;

type
  /// <summary>
  ///   ID3RenderGui over a gui of IdTech4\Gui: Redraw is idUserInterfaceLocal::Redraw, whose device context draws
  ///   into the gui model of the renderer. The gui is not owned (the manager of the guis owns it)
  /// </summary>
  TD3RenderGuiAdapter = class(TInterfacedObject, ID3RenderGui)
  strict private
    FGui: TGuiUserInterface;
  public
    /// <summary>EArgumentNilException when the gui is nil</summary>
    constructor Create(const AGui: TGuiUserInterface);
    /// <summary>Redraws the gui at the time (milliseconds)</summary>
    procedure Redraw(const ATime: Integer);
  end;

implementation

uses
  System.SysUtils;

{ TD3RenderGuiAdapter }

constructor TD3RenderGuiAdapter.Create(const AGui: TGuiUserInterface);
begin
  inherited Create;
  if not Assigned(AGui) then
    raise EArgumentNilException.Create('AGui');
  FGui := AGui;
end;

procedure TD3RenderGuiAdapter.Redraw(const ATime: Integer);
begin
  FGui.Redraw(ATime);
end;

end.
