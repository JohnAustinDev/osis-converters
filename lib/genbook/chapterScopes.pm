# This file is part of "osis-converters".
#
# Copyright 2026 John Austin (gpl.programs.info@gmail.com)
#
# "osis-converters" is free software: you can redistribute it and/or
# modify it under the terms of the GNU General Public License as
# published by the Free Software Foundation, either version 2 of
# the License, or (at your option) any later version.
#
# "osis-converters" is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with "osis-converters".  If not, see
# <http://www.gnu.org/licenses/>.

use strict;

our ($XPC, $XML_PARSER, $OSISBOOKSRE);

# The most chapter scopes that xulsword will accept (see xulsword
# C.Server.maxDataObjectKeys).
my $MAX_CHAPTER_SCOPES = 1300;

# Elements which may be a whole line or paragraph of a chapter.
my $BLOCK = 'self::osis:title or self::osis:p or self::osis:l or
    self::osis:item or self::osis:cell or self::osis:head or
    self::osis:salute or self::osis:closer or self::osis:div';

# Returns the value of the SWORD config ChapterScopes entry for a GenBook
# OSIS file that is ready for import by xml2gbs, or '' if none of its
# chapters have a scope. The value is a JSON object on a single line: each
# key is the order path of a chapter, where the first chapter of each
# parent is 1, and the introduction to a parent is 0. Each value is the
# scope of that chapter (see chapterScope). See ChapterScopes in xulsword.
#
# The full references left by sword.xsl in annotateRef (since SWORD links
# must be shortened) are removed from the OSIS file after being read.
sub chapterScopes {
  my $osisP = shift;

  my $xml = $XML_PARSER->parse_file($$osisP);

  # Build the same tree of keys that xml2gbs will. Chapters having the same
  # path are a single chapter, whose content is that of the last of them.
  my %root = ('children' => []);
  my (%nodes, @order);
  foreach my $div ($XPC->findnodes('//osis:div[@osisID]', $xml)) {
    my $path = join('/', map($_->getAttribute('osisID'),
        $XPC->findnodes('ancestor-or-self::osis:div[@osisID]', $div)));
    # The SWORD engine takes '/' in a name to be a level of the path.
    my $nodeP = \%root;
    my $key = '';
    foreach my $name (grep($_ ne '', split(/\//, $path))) {
      $key .= "/$name";
      if (!$nodes{$key}) {
        $nodes{$key} = {
          'children' => [],
          'order' => [
            ($nodeP->{'order'} ? @{$nodeP->{'order'}} : ()),
            1 + @{$nodeP->{'children'}}
          ],
        };
        push(@{$nodeP->{'children'}}, $nodes{$key});
        push(@order, $nodes{$key});
      }
      $nodeP = $nodes{$key};
    }
    $nodeP->{'scope'} = &chapterScope($div);
  }

  my @entries;
  foreach my $nodeP (@order) {
    if (!$nodeP->{'scope'}) {next;}
    push(@entries, '"' .
      join('/', @{$nodeP->{'order'}}, (@{$nodeP->{'children'}} ? 0 : ())) .
      '":"' . $nodeP->{'scope'} . '"');
  }

  my @fullRefs = $XPC->findnodes('//osis:reference/@annotateRef', $xml);
  if (@fullRefs) {
    foreach (@fullRefs) {$_->unbindNode();}
    &writeXMLFile($xml, $osisP);
  }

  &Report("Found ".@entries." of ".@order." GenBook chapter(s) having a Scripture scope (ChapterScopes).");

  if (@entries > $MAX_CHAPTER_SCOPES) {
    &Warn("ChapterScopes has ".@entries." entries, so it will not be included in the SWORD config file.",
"The xulsword front-end does not accept more than $MAX_CHAPTER_SCOPES chapter scopes.");
    return '';
  }

  # All order paths and OSIS references are free of characters which would
  # need to be escaped in JSON.
  return (@entries ? '{' . join(',', @entries) . '}' : '');
}

# Returns a space separated list of the OSIS references which are the scope
# of a chapter, in document order, or '' if there are none. These are the
# Scripture reference links of every parallel reference title (USFM \r) in
# the chapter, wherever it is, and also those of any lines or paragraphs at
# the end of the chapter which have nothing but links and punctuation (text
# which just happens to have links is not the scope of a chapter).
sub chapterScope {
  my $div = shift;

  # Group the chapter's text nodes into lines or paragraphs.
  my @texts; &chapterTexts($div, \@texts);
  my (@blocks, $last);
  foreach my $text (@texts) {
    my $block = @{$XPC->findnodes("ancestor::*[$BLOCK][1]", $text)}[0];
    if (!$last || !$block->isSameNode($last)) {
      push(@blocks, {
        'texts' => [],
        'parallel' => $block->localname eq 'title' &&
            $block->getAttribute('type') eq 'parallel',
      });
      $last = $block;
    }
    push(@{$blocks[-1]->{'texts'}}, $text);
  }

  my @scope;
  my $atEnd = 1;
  foreach my $blockP (reverse @blocks) {
    if (!$atEnd && !$blockP->{'parallel'}) {next;}
    my @refs = &blockRefs($blockP);
    if (!@refs) {$atEnd = 0;}
    unshift(@scope, @refs);
  }

  my %seen;
  return join(' ', grep(!$seen{$_}++, @scope));
}

# Appends the non-empty text nodes of a chapter to $textsAP, apart from
# notes and figures. Like xml2gbs, the content of sub-chapters and anything
# that follows them is not part of the chapter. Returns 1 when a sub-chapter
# is reached.
sub chapterTexts {
  my $node = shift;
  my $textsAP = shift;

  foreach my $child ($node->childNodes()) {
    if ($child->nodeType == XML::LibXML::XML_TEXT_NODE()) {
      if ($child->data =~ /\S/) {push(@{$textsAP}, $child);}
    }
    elsif ($child->nodeType == XML::LibXML::XML_ELEMENT_NODE()) {
      if ($child->localname =~ /^(note|figure)$/) {next;}
      if ($child->localname eq 'div' && $child->hasAttribute('osisID')) {
        return 1;
      }
      if (&chapterTexts($child, $textsAP)) {return 1;}
    }
  }

  return 0;
}

# Returns the OSIS references of a parallel reference title, or of a line or
# paragraph that consists of Scripture reference links. Otherwise an empty
# list is returned.
sub blockRefs {
  my $blockP = shift;

  my $parallel = $blockP->{'parallel'};

  my $refRE = "($OSISBOOKSRE)(\\.\\d+(\\.\\d+)?)?";

  my (@refs, $last);
  foreach my $text (@{$blockP->{'texts'}}) {
    my $link = @{$XPC->findnodes(
        'ancestor::osis:reference[@osisRef][1]', $text)}[0];
    if (!$link) {
      if (!$parallel && $text->data =~ /[\p{L}\p{N}]/) {return ();}
      next;
    }
    if ($last && $link->isSameNode($last)) {next;}
    $last = $link;

    my $osisRef = ($link->hasAttribute('annotateRef')
        ? $link->getAttribute('annotateRef')
        : $link->getAttribute('osisRef'));
    foreach my $ref (split(/\s+/, $osisRef)) {
      $ref =~ s/^\w+://;         # work prefix
      $ref =~ s/![^\-]*//g;      # verse part or other extension
      if ($ref =~ /^$refRE(\-$refRE)?$/) {push(@refs, $ref);}
      elsif (!$parallel) {return ();}
    }
  }

  return @refs;
}

1;
