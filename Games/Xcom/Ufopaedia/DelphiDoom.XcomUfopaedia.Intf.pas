{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ufopaedia library - what a screen of the Ufopaedia asks    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomUfopaedia.Intf;

{$I DelphiDoom.XcomUfopaedia.inc}

interface

uses
  DelphiDoom.XcomSurface.SurfaceSet, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomMod.ArticleDefinition;

type
  /// <summary>
  ///   The moves between the screens of the Ufopaedia (Ufopaedia::open, openArticle, next, prev): the object creates
  ///   the state of each article and gives it to the game
  /// </summary>
  IXcomUfopaediaNavigator = interface
    ['{0F4C9D17-8A25-4B6E-B3D9-71E6A2C5F083}']
    /// <summary>Ufopaedia::open: the screen with the buttons of the sections</summary>
    procedure Open;
    /// <summary>The list of the articles of a section (UfopaediaSelectState)</summary>
    procedure OpenSection(const ASection: string);
    /// <summary>Ufopaedia::openArticle(id): opens the article if it is available; otherwise nothing</summary>
    procedure OpenArticle(const AArticleId: string); overload;
    /// <summary>Ufopaedia::openArticle(definition)</summary>
    procedure OpenArticle(AArticle: TXcomArticleDefinition); overload;
    /// <summary>Ufopaedia::next: replaces the article on the screen with the next available one (the first after the last)</summary>
    procedure Next;
    /// <summary>Ufopaedia::prev: replaces the article on the screen with the previous available one</summary>
    procedure Prev;
  end;

implementation

end.
