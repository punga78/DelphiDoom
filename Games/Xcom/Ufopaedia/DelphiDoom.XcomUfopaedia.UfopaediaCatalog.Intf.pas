{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom ufopaedia library - what a screen of the Ufopaedia asks    }
{  Derived from OpenXcom (the OpenXcom Developers), available under the GNU    }
{  General Public License, version 3 or (at your option) any later version;    }
{  see Games\Xcom\Formats\README.md for the license of this unit               }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.XcomUfopaedia.UfopaediaCatalog.Intf;

{$I DelphiDoom.XcomUfopaedia.inc}

interface

uses
  DelphiDoom.XcomSurface.SurfaceSet, DelphiDoom.XcomMod.Ruleset, DelphiDoom.XcomMod.ArticleDefinition;

type
  /// <summary>
  ///   The articles that the player can read now (the static functions of Ufopaedia that only look at the saved
  ///   game and at the rules). No method changes the state
  /// </summary>
  IXcomUfopaediaCatalog = interface
    ['{6B1E3C52-4D0A-4E7B-9A31-5C2F8E7D1A40}']
    /// <summary>The rules that the articles describe (not owned)</summary>
    function Rules: TXcomRuleset;
    /// <summary>Mod::getSurfaceSet: nil when the program does not have the set</summary>
    function Sprites(const AName: string): TXcomSurfaceSet;
    /// <summary>Mod::getUfopaediaCategoryList: the sections in the order of the buttons</summary>
    function Sections: TArray<string>;
    /// <summary>Ufopaedia::isArticleAvailable: the research that the article requires is done</summary>
    function IsArticleAvailable(AArticle: TXcomArticleDefinition): Boolean;
    /// <summary>Ufopaedia::getAvailableArticles: the available articles that have a section, in the order of the rules</summary>
    function AvailableArticles: TArray<TXcomArticleDefinition>;
    /// <summary>Ufopaedia::list: the available articles of a section</summary>
    function List(const ASection: string): TArray<TXcomArticleDefinition>;
    /// <summary>
    ///   Ufopaedia::getArticleIndex: the index of an article among the available ones, or -1. The article is looked
    ///   for by its id, then by its id with _UC, then by the research it requires: AArticleId becomes the id found
    /// </summary>
    function ArticleIndex(var AArticleId: string): Integer;
  end;

implementation

end.
