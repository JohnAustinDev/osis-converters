# This file is part of "osis-converters".
# 
# Copyright 2019 John Austin (gpl.programs.info@gmail.com)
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

our ($SCRD, $MOD, $INPD, $MAINMOD, $MAININPD, $DICTMOD, $DICTINPD, $TMPDIR);
our ($XPC, $XML_PARSER, $READLAYER);

require("$SCRD/lib/genbook/chapterScopes.pm");

# Standard number of chapters in: Book intro, OT, NT, maps+pics
my @CB_SECTION_CHAPS = (0, 133, 113, 23);

# The sections which are testaments. Their chapters may differ in number
# and order from the standard.
my %CB_TESTAMENTS = ('2' => 'ot', '3' => 'nt');

# The standard image of each chapter, or else the reference of a chapter
# that has only text (or a project specific picture of text). This table is
# never used to choose an image, since images are only looked up by title
# reference. It is used to check chapter order, and to suggest a title
# reference when a lookup fails.
my %CB_IMAGES = ('ot.1' => '015','ot.2' => '017','ot.3' => '019','ot.4' => '021','ot.5' => '023','ot.6' => '025','ot.7' => '027','ot.8' => '029','ot.9' => '031','ot.10' => '033','ot.11' => '035','ot.12' => '037','ot.13' => '039','ot.14' => '041','ot.15' => '043','ot.16' => '045','ot.17' => '047','ot.18' => '049','ot.19' => '051','ot.20' => '053','ot.21' => '055','ot.22' => '057','ot.23' => '059','ot.24' => '061','ot.25' => '063','ot.26' => '065','ot.27' => '067','ot.28' => '069','ot.29' => '071','ot.30' => '073','ot.31' => '075','ot.32' => '077','ot.33' => '079','ot.34' => '081','ot.35' => '083','ot.36' => '085','ot.37' => '087','ot.38' => '089','ot.39' => '091','ot.40' => '093','ot.41' => '095','ot.42' => '097','ot.43' => '099','ot.44' => '101','ot.45' => '103','ot.46' => '105','ot.47' => '107','ot.48' => '109','ot.49' => '111','ot.50' => '113','ot.51' => '115','ot.52' => '117','ot.53' => '119','ot.54' => '121','ot.55' => '123','ot.56' => '125','ot.57' => '127','ot.58' => '129','ot.59' => '131','ot.60' => '133','ot.61' => '135','ot.62' => '137','ot.63' => '139','ot.64' => '141','ot.65' => '143','ot.66' => '145','ot.67' => '147','ot.68' => '149','ot.69' => '151','ot.70' => '153','ot.71' => '155','ot.72' => '157','ot.73' => '159','ot.74' => '161','ot.75' => '163','ot.76' => '165','ot.77' => '167','ot.78' => '169','ot.79' => '171','ot.80' => '173','ot.81' => '175','ot.82' => '177','ot.83' => '179','ot.84' => '181','ot.85' => '183','ot.86' => '185','ot.87' => '187','ot.88' => '189','ot.89' => '191','ot.90' => '193','ot.91' => '195','ot.92' => '197','ot.93' => '199','ot.94' => '201','ot.95' => '203','ot.96' => '205','ot.97' => '207','ot.98' => '209','ot.99' => '211','ot.100' => '213','ot.101' => '215','ot.102' => '217','ot.103' => '219','ot.104' => '221','ot.105' => '223','ot.106' => '225','ot.107' => '227','ot.108' => '229','ot.109' => '231','ot.110' => '233','ot.111' => '235','ot.112' => '237','ot.113' => '239','ot.114' => '241','ot.115' => '243','ot.116' => '245','ot.117' => '247','ot.118' => '249','ot.119' => '251','ot.120' => '253','ot.121' => '255','ot.122' => 'Ps.118.105','ot.123' => '259','ot.124' => '261','ot.125' => '263','ot.126' => '265','ot.127' => '267','ot.128' => '269','ot.129' => '271','ot.130' => '273','ot.131' => '275','ot.132' => '277','ot.133' => '279','nt.1' => '287','nt.2' => '289','nt.3' => '291','nt.4' => '293','nt.5' => '295','nt.6' => '297','nt.7' => '299','nt.8' => '301','nt.9' => '303','nt.10' => '305','nt.11' => '307','nt.12' => '309','nt.13' => '311','nt.14' => '313','nt.15' => '315','nt.16' => '317','nt.17' => '319','nt.18' => '321','nt.19' => '323','nt.20' => '325','nt.21' => '327','nt.22' => '329','nt.23' => '331','nt.24' => '333','nt.25' => 'Matt.6.9-Matt.6.13','nt.26' => '337','nt.27' => 'Matt.7.12','nt.28' => '341','nt.29' => '343','nt.30' => '345','nt.31' => '347','nt.32' => '349','nt.33' => '351','nt.34' => '353','nt.35' => '355','nt.36' => '357','nt.37' => '359','nt.38' => '361','nt.39' => '363','nt.40' => '365','nt.41' => '367','nt.42' => '369','nt.43' => '371','nt.44' => '375','nt.45' => '379','nt.46' => '381','nt.47' => '383','nt.48' => '377','nt.49' => '385','nt.50' => '387','nt.51' => '389','nt.52' => '391','nt.53' => '393','nt.54' => '397','nt.55' => '399','nt.56' => '401','nt.57' => '403','nt.58' => '405','nt.59' => '407','nt.60' => '409','nt.61' => '411','nt.62' => '413','nt.63' => '415','nt.64' => '417','nt.65' => '419','nt.66' => '421','nt.67' => '423','nt.68' => '425','nt.69' => '427','nt.70' => '429','nt.71' => '431','nt.72' => '433','nt.73' => '435','nt.74' => '437','nt.75' => '439','nt.76' => '441','nt.77' => '443','nt.78' => '445','nt.79' => '447','nt.80' => '449','nt.81' => '451','nt.82' => '453','nt.83' => '455','nt.84' => '457','nt.85' => '459','nt.86' => '461','nt.87' => '463','nt.88' => '465','nt.89' => '467','nt.90' => '469','nt.91' => '471','nt.92' => '473','nt.93' => '475','nt.94' => '477','nt.95' => '479','nt.96' => '481','nt.97' => '483','nt.98' => '485','nt.99' => '487','nt.100' => '489','nt.101' => '491','nt.102' => '493','nt.103' => '495','nt.104' => '497','nt.105' => '499','nt.106' => '1Cor.13.4-1Cor.13.13','nt.107' => '503','nt.108' => '505','nt.109' => '507','nt.110' => '509','nt.111' => '511','nt.112' => '513','nt.113' => '515');

# Children's Bibles have the structure below. Check that structure now and
# return 1 if all is well. The order of chapters within a testament, and
# the number of them, may differ from the standard, since they are viewed
# in parallel according to their scopes (see chapterScopes.pm), so there
# are only warnings about these:
# <div type="book" osisID="English Children's Bible">
#   <figure cover/><figure letter/>
#   <div type="majorSection" osisID="About this Book">This is the book introduction</div>
#   <div type="majorSection" osisID="Old Testament">
#     This is the testament intro (maybe just a title)
#     <div type="chapter" osisID="Chapter"></div> (normally 133 of these)
#   </div>
#   <div type="majorSection" osisID="New Testament">
#     This is the testament intro (maybe just a title)
#     <div type="chapter" osisID="Chapter"></div> (normally 113 of these)
#   </div>
#   <div type="majorSection" osisID="Maps and pictures">
#     This is the Maps and pictures introduction (maybe just a title)
#     <div type="chapter" osisID="Chapter"></div> (23 of these)
#   </div>
# </div> 
sub checkChildrensBibleStructure {
  my $osis = shift;
  
  &Log("\nCHECKING CHILDREN'S BIBLE STRUCTURE IN $osis...\n");
  
  my $xml = $XML_PARSER->parse_file($osis);
  my @divs = &getCBDivs($xml);
  my $success = (@divs ? 1:0);
  for (my $x=1; $x<=@CB_SECTION_CHAPS; $x++) {
    &Note("Checking section #$x:");
    if (!&checkCBsection(@divs[$x], $x)) {$success = 0;}
  }
  
  $success &= &checkAdjustCBImages(\$osis, 1);
  
  if ($success) {&Note("There are no problems with the Children's Bible structure.");}
  
  return $success;
}

sub getCBDivs {
  my $xml = shift;
  
  my $success = 1;
  my @divs = ();
  my @books = $XPC->findnodes('/osis:osis/osis:osisText/osis:div', $xml);
  if (@books != 1) {&Error("Number of books divs is ".@books, "There should be a single div type='book'"); $success = 0;}
  if (@books[0]->getAttribute('type') ne 'book') {&Error("Book div type is '".@books[0]->getAttribute('type')."'", "The type should be 'book'"), $success = 0;}
  push (@divs, @books[0]);
  
  my @sections = $XPC->findnodes('child::osis:div', @books[0]);
  if (@sections != @CB_SECTION_CHAPS) {&Error("Number of sections is ".@sections, "There should be ".@CB_SECTION_CHAPS." sections: book introduction, Old Testament, New Testament and images."), $success = 0;}
  push (@divs, @sections);
  
  return ($success ? @divs:());
}

sub checkCBsection {
  my $s = shift;
  my $secnum = shift;
  
  my $numchaps = @CB_SECTION_CHAPS[($secnum-1)];
  
  my $success = 1;
  if ($s->getAttribute('type') ne 'majorSection') {&Error("Section type is '".$s->getAttribute('type')."'", "Section type should be 'majorSection'."), $success = 0;}
  
  my @intro = $XPC->findnodes('descendant::text()[normalize-space()][1][not(ancestor::osis:div[@type="chapter"])]', $s);
  if (!@intro[0]) {&Error("<-Section introduction has no text.", "The introduction should at least be a title."), $success = 0;}
  
  my @chaps = $XPC->findnodes('child::osis:div[@type="chapter"]', $s);
  if (@chaps != $numchaps) {
    if ($CB_TESTAMENTS{$secnum}) {
      &Warn("<-Section has ".@chaps." chapters.", "There are normally $numchaps chapters.");
    }
    else {
      &Error("<-Section has ".@chaps." chapters.", "There should be $numchaps chapters.");
      $success = 0;
    }
  }
  
  return $success;
}

# The images of Old and New Testament chapters are looked up by the title
# references of each chapter (USFM \r, see chapterScope). This replaces the
# image names that came from SFM (which may have any numbering scheme) with
# those that were found, so it must be run after Scripture references have
# been parsed. If an image is not found, an error is logged, including the
# EVAL_REGEX that should fix it, and the chapter will have no image. Images
# in the project's own images directory are left alone. Also, the letter.jpg
# is marked as a special image.
#
# If checkOnly is set, nothing is changed, and the images are checked.
sub checkAdjustCBImages {
  my $osisP = shift;
  my $checkOnly = shift;

  my $xml = $XML_PARSER->parse_file($$osisP);

  my $success = 1;
  my @divs = &getCBDivs($xml);
  if (!@divs) {return 0;}

  my @chapters;
  foreach my $s (sort keys %CB_TESTAMENTS) {
    my @chs = $XPC->findnodes('child::osis:div[@type="chapter"]', @divs[$s]);
    for (my $ch=0; $ch<@chs; $ch++) {
      my @figs = $XPC->findnodes('descendant::osis:figure', @chs[$ch]);
      my $src = (@figs[0] ? @figs[0]->getAttribute('src'):'');
      my $title = @{$XPC->findnodes('child::osis:title[1]', @chs[$ch])}[0];
      push(@chapters, {
        'testament' => $CB_TESTAMENTS{$s},
        'number'    => $ch+1,
        'count'     => scalar(@chs),
        'standard'  => @CB_SECTION_CHAPS[$s-1],
        'title'     => ($title ? $title->textContent:''),
        'name'      => "Children's Bible ".$CB_TESTAMENTS{$s}." chapter ".($ch+1)." (osisID=".@chs[$ch]->getAttribute('osisID').")",
        'fig'       => @figs[0],
        'figs'      => scalar(@figs),
        'src'       => $src,
        'local'     => ($src && -e "$MAININPD/$src"),
        'refs'      => [ split(/\s+/, &chapterScope(@chs[$ch])) ],
      });
    }
  }

  # Find the image of each chapter. No two chapters may have the same image.
  my $imagesP = &cbImages();
  my %used;
  foreach my $c (@chapters) {
    if ($c->{'local'}) {next;}
    my ($num, $why) = &lookupCBImage($c->{'refs'}, $imagesP);
    if ($num && $used{$num}) {
      $why = "Its image would be $num, but that is already the image of ".$used{$num}{'name'}.".";
    }
    elsif ($num) {
      $c->{'image'} = $num;
      $used{$num} = $c;
    }
    $c->{'why'} = $why;
  }

  # Without Scripture reference links, every lookup will fail.
  my $noLinks = !&conf('AddScripRefLinks');
  if ($noLinks && !$checkOnly) {
    &Error("Children's Bible images cannot be looked up, because AddScripRefLinks is not 'true'.",
"Images are looked up using the links of chapter title references, so set AddScripRefLinks to 'true' in config.conf.");
  }

  foreach my $c (@chapters) {
    my $fnum = $c->{'src'};
    my $ip = ($fnum =~ s/^(.*?)\/([^\/\.]+)\.jpg$/$2/ ? $1:'./images');

    if (!$checkOnly) {
      if (!$c->{'fig'}) {next;}
      if ($c->{'local'}) {
        # Every chapter having a picture must have a title reference
        if (!@{$c->{'refs'}} && !$noLinks) {
          $c->{'why'} = "It has no title reference.";
          &cbLookupError($c, \@chapters, $imagesP, \%used);
        }
      }
      elsif ($c->{'image'}) {
        if ($fnum ne $c->{'image'}) {
          &Note("Changing image of ".$c->{'name'}." from $fnum to ".$c->{'image'}.".");
          $c->{'fig'}->setAttribute('src', "$ip/".$c->{'image'}.".jpg");
        }
      }
      else {
        if (!$noLinks) {&cbLookupError($c, \@chapters, $imagesP, \%used);}
        $c->{'fig'}->unbindNode();
      }
      next;
    }

    if ($c->{'local'}) {next;}

    if ($c->{'figs'} > 1) {
      &Error($c->{'name'}." has multiple figure elements.", "Each chapter should have at most one figure element.");
      $success = 0;
    }

    if (!$c->{'fig'}) {
      if ($c->{'image'}) {
        &Error($c->{'name'}." is missing its figure element.", "This chapter is supposed to have a figure element, whose image is ".$c->{'image'}.", but it does not.");
        $success = 0;
      }
      else {
        &Warn($c->{'name'}." has no figure element.", "If this chapter should have a picture, see the image lookup errors of sfm2osis.");
      }
    }
    elsif (!$c->{'image'}) {
      &Error("Image lookup failed for ".$c->{'name'}.": ".$c->{'why'}, "Run sfm2osis again for the solution.");
      $success = 0;
    }
    elsif ($fnum ne $c->{'image'}) {
      &Error("The image of ".$c->{'name'}." is $fnum but it should be ".$c->{'image'}.".", "This image is not correct according to the title references of the chapter.");
      $success = 0;
    }
  }

  if ($checkOnly) {&checkCBOrder(\@chapters);}

  my $letter = @{$XPC->findnodes('//osis:figure[@src="./images/letter.jpg"][1]', $xml)}[0];
  if ($letter) {
    $letter->setAttribute('subType', 'x-letter-image');
    &Note("Added subType='x-letter-image' to letter.jpg");
  }

  if (!$checkOnly) {&writeXMLFile($xml, $osisP);}

  return $success;
}

# Returns the number of the image that belongs to a chapter having the given
# title references, or else '' and the reason why there is none.
#
# An image must have the chapter's first reference. If more than one image
# does, it is the one having the most of the chapter's references, and then
# the one having the fewest other references.
sub lookupCBImage {
  my $refsAP = shift;
  my $imagesP = shift;

  if (!@{$refsAP}) {return ('', "It has no title reference.");}

  my $first = @{$refsAP}[0];
  my %mine = map {($_ => 1)} @{$refsAP};

  my (@best, $bestN, $bestX);
  foreach my $num (sort keys %{$imagesP}) {
    my @refs = @{$imagesP->{$num}{'refs'}};
    if (!grep($_ eq $first, @refs)) {next;}
    my $n = grep($mine{$_}, @refs);
    my $x = @refs - $n;
    if (!@best || $n > $bestN || ($n == $bestN && $x < $bestX)) {
      @best = ($num); $bestN = $n; $bestX = $x;
    }
    elsif ($n == $bestN && $x == $bestX) {push(@best, $num);}
  }

  if (!@best) {return ('', "No image has its first title reference, $first.");}
  if (@best > 1) {return ('', "Its title references (".join(' ', @{$refsAP}).") belong equally to images ".join(', ', @best).".");}

  return (@best[0], '');
}

# Logs an error for a chapter whose picture has no title reference, or whose
# title reference has no image. The solution includes an EVAL_REGEX which
# inserts or corrects the title reference.
sub cbLookupError {
  my $c = shift;
  my $chaptersAP = shift;
  my $imagesP = shift;
  my $usedP = shift;

  # Suggest an image and a reference, for the user to verify.
  my $standard = &cbStandardImage($c, $chaptersAP);
  my $imageP = $imagesP->{$standard};
  my (@refs, $note);
  if ($imageP) {
    @refs = @{$imageP->{'refs'}};
    $note = "\nVerify that image $standard is correct for this chapter: ".$imageP->{'file'};
    if ($usedP->{$standard}) {
      $note .= "\nIf so, the title reference of ".$usedP->{$standard}{'name'}." is incorrect.";
    }
  }
  elsif ($standard && $standard !~ /^\d+$/) {@refs = ($standard);}

  my $sfmP = &cbSFM($c, $chaptersAP);

  # An insertion adds a reference to the end of a chapter. Otherwise the
  # chapter's first reference needs to be changed.
  my ($ref) = grep({
      my ($num) = &lookupCBImage([ @{$c->{'refs'}}, $_ ], $imagesP);
      $num eq $standard || !@{$c->{'refs'}};
    } @refs);
  my $insert = ($ref || !@{$c->{'refs'}} || ($sfmP && $sfmP->{'text'} !~ /\\r\s/));
  if (!$ref) {
    my ($chap) = (@{$c->{'refs'}}[0] =~ /^([^\.\-]+\.\d+)\b/);
    ($ref) = ((grep(/^\Q$chap\E(\.|$)/, @refs)), @refs);
  }

  my $text = ($ref ? &cbLocalReference($ref, $insert):'REFERENCE');
  if ($ref && $insert) {$text .= "|$ref";}

  my $id = ($sfmP ? quotemeta($sfmP->{'id'}):'CHAPTER');
  my $regex = 'EVAL_REGEX('.($sfmP ? $sfmP->{'run'}:'./sfm/FILE').'):' . ($insert
    ? 's/^(\\\\c '.$id.'\s*\n.*?)\s*(?=\n\\\\(?:c|toc\d?|mt\d?|periph|id)\b|\z)/$1\n\\\\r '.$text.'/ms'
    : 's/^(\\\\c '.$id.'\s*\n.*?\\\\r )[^;\n]*/${1}'.$text.'/ms');

  &Error("Image lookup failed for ".$c->{'name'}.": ".$c->{'why'},
($insert ? "Insert":"Correct")." the title reference of this chapter by adding the following as
the last EVAL_REGEX before the file's RUN command in CF_sfm2osis.txt:
$regex" .
(!$ref ? "\nReplace REFERENCE with the chapter's title reference. It must be one which\nis in the name of the image file, or else be added to that name.":'') .
($text =~ /^BOOK\b/ ? "\nReplace BOOK with the name of the Bible book of $ref.":'') .
(!$sfmP ? "\nReplace FILE and CHAPTER with the SFM file and \\c number of this chapter.":'') .
$note);
}

# Returns the value from %CB_IMAGES which most likely belongs to a chapter,
# judging by the chapters around it whose images were found, or else by the
# chapter's number if the testament has the standard number of chapters.
sub cbStandardImage {
  my $c = shift;
  my $chaptersAP = shift;

  my %order = &cbOrder($c->{'testament'});
  my ($prev, $prevN, $next, $nextN) = (0, 0, $c->{'count'}+1, $c->{'standard'}+1);
  foreach my $c2 (@{$chaptersAP}) {
    if ($c2->{'testament'} ne $c->{'testament'} || !$order{$c2->{'image'}}) {next;}
    if ($c2->{'number'} < $c->{'number'}) {
      $prev = $c2->{'number'}; $prevN = $order{$c2->{'image'}};
    }
    elsif ($c2->{'number'} > $c->{'number'}) {
      $next = $c2->{'number'}; $nextN = $order{$c2->{'image'}};
      last;
    }
  }

  my $n;
  if ($next - $prev == $nextN - $prevN) {$n = $prevN + $c->{'number'} - $prev;}
  elsif ($c->{'count'} == $c->{'standard'}) {$n = $c->{'number'};}

  return ($n ? $CB_IMAGES{$c->{'testament'}.".$n"}:'');
}

# Returns a hash of the standard chapter number of each image of a testament.
sub cbOrder {
  my $testament = shift;

  my %order;
  foreach my $k (keys %CB_IMAGES) {
    if ($k =~ /^\Q$testament\E\.(\d+)$/) {$order{$CB_IMAGES{$k}} = $1;}
  }

  return %order;
}

# Returns the RUN target, \c tag value and text of a chapter in SFM, after
# any EVAL_REGEX commands were applied, or '' if it could not be determined.
sub cbSFM {
  my $c = shift;
  my $chaptersAP = shift;

  my $norm = sub {
    my $t = shift;
    $t =~ s/\\\+?\w+\*?//g;
    $t =~ s/[^\p{L}\p{N}]//g;
    return lc($t);
  };

  my $title = &$norm($c->{'title'});
  my @found;
  foreach my $f (&cbSFMFiles()) {
    foreach my $text (split(/^(?=\\c\s)/m, $f->{'text'})) {
      if ($text !~ /^\\c\s+(\S[^\n]*?)\s*\n\s*\\cl\s+(.*?)(?=\n\s*\\|\z)/s) {next;}
      my ($id, $cl) = ($1, $2);
      if (&$norm($cl) ne $title) {next;}
      my $n = () = $f->{'text'} =~ /^\\c \Q$id\E\s*$/mg;
      if ($n != 1) {return '';}
      push(@found, {'run' => $f->{'run'}, 'id' => $id, 'text' => $text});
    }
  }

  # Chapters may have the same title
  my @same = grep(&$norm($_->{'title'}) eq $title, @{$chaptersAP});
  if (@found != @same) {return '';}
  for (my $i=0; $i<@same; $i++) {
    if (@same[$i] == $c) {return @found[$i];}
  }
  return '';
}

sub cbSFMFiles {
  my @files;
  if (open(CBCF, $READLAYER, "$MAININPD/CF_sfm2osis.txt")) {
    foreach my $run (map {/^RUN:\s*(.*?)\s*$/ ? $1:()} <CBCF>) {
      my $name = $run; $name =~ s/^.*\///;
      my $file = (-e "$TMPDIR/sfm/$name" ? "$TMPDIR/sfm/$name":"$MAININPD/$run");
      if (!open(CBSFM, $READLAYER, $file)) {next;}
      push(@files, {'run' => $run, 'text' => join('', <CBSFM>)});
      close(CBSFM);
    }
    close(CBCF);
  }
  return @files;
}

# Returns a Scripture reference as text, using a book name from
# CF_addScripRefLinks.txt. The name which is most used by existing title
# references is chosen.
#
# If bookOnly is set, a reference to chapter 1 is taken to be a reference to
# the whole book, whose text is only the name of the book. Such text can't be
# parsed, so it must be given an explicit target: Genesis|Gen.1
sub cbLocalReference {
  my $osisRef = shift;
  my $bookOnly = shift;

  if ($osisRef !~ /^([^\.\-]+)\.(\d+)(?:\.(\d+)(?:\-\1\.\2\.(\d+))?)?$/) {return $osisRef;}
  my ($bk, $ch, $vs, $lv) = ($1, $2, $3, $4);

  my @titles = map {($_->{'text'} =~ /\\r\s+([^\n]*)/g)} &cbSFMFiles();
  my ($name, $most) = ('BOOK', -1);
  if (open(CBCF, $READLAYER, "$MAININPD/CF_addScripRefLinks.txt")) {
    while (<CBCF>) {
      if ($_ !~ /^\Q$bk\E\s*=\s*(.+?)\s*$/) {next;}
      my $n = $1;
      my $count = grep(/(^|;\s*)\Q$n\E/, @titles);
      # otherwise prefer capitals, if they are used by title references
      if (!$count && $n eq uc($n) && grep(/\p{Lu}{4}/, @titles) > @titles/2) {$count = 0.5;}
      if ($count > $most) {$name = $n; $most = $count;}
    }
    close(CBCF);
  }

  if ($bookOnly && $ch == 1 && !$vs) {return $name;}

  return "$name $ch" . ($vs ? ":$vs":'') . ($lv ? "-$lv":'');
}

# Warns about chapters which are not in the standard order.
sub checkCBOrder {
  my $chaptersAP = shift;

  my ($testament, %order, $last);
  foreach my $c (@{$chaptersAP}) {
    if ($c->{'testament'} ne $testament) {
      $testament = $c->{'testament'};
      %order = &cbOrder($testament);
      $last = 0;
    }
    my $n = ($c->{'image'} ? $order{$c->{'image'}}:'');
    if (!$n) {next;}
    if ($n < $last) {
      &Warn($c->{'name'}." is not in the standard order.", "This is normally chapter $n of its testament, but it follows chapter $last.");
    }
    $last = $n;
  }
}

# Returns a pointer to a hash of the CB_Common chapter images. Each key is an
# image number, and each value has the 'file' path of that image and its
# title 'refs'.
#
# Image file names are the image number followed by the first title reference
# of chapters having that image: <number>[_<reference>]*.jpg
# When different editions have a different first title reference, then each
# of these is included. Other title references are only included if chapters
# with a different image have the same first reference. A range of verses in
# one chapter has only the verse number at the end:
# 019_Gen.1.26-31_Gen.1.26-30.jpg
my %CB_COMMON_IMAGES;
sub cbImages {
  my $dir = "$MAININPD/../CB_Common/images/copyright";

  if ($CB_COMMON_IMAGES{$dir}) {return $CB_COMMON_IMAGES{$dir};}

  my %images;
  if (!opendir(IMGS, $dir)) {
    &Error("Could not read Children's Bible images directory $dir.");
    return \%images;
  }
  my @files = sort grep(/\.jpg$/i, readdir(IMGS));
  closedir(IMGS);

  my $refRE = '\d?[A-Za-z]+\.\d+(?:\.\d+)?';
  foreach my $file (@files) {
    my $name = $file; $name =~ s/\.jpg$//i;
    my ($num, @names) = split(/_/, $name);
    if ($num !~ /^\d{3}$/) {
      &Error("Unexpected Children's Bible image file name: $file", "The name should begin with a three digit number.");
      next;
    }
    if ($images{$num}) {
      &Error("Multiple Children's Bible images have number $num: $file", "Image numbers must be unique.");
      next;
    }
    my @refs;
    foreach my $ref (@names) {
      $ref =~ s/^([^\.]+\.\d+)(\.\d+)\-(\d+)$/$1$2-$1.$3/;
      if ($ref =~ /^$refRE(\-$refRE)?$/) {push(@refs, $ref);}
      else {&Error("Unexpected reference '$ref' in Children's Bible image file name: $file", "See cbImages() in cb.pm for the format of image names.");}
    }
    $images{$num} = {'file' => "$dir/$file", 'refs' => \@refs};
  }

  $CB_COMMON_IMAGES{$dir} = \%images;
  return \%images;
}

# Children's Bible figure src have special local paths, so handle them here.
# Return '' on failure or the local path to the image on success.
sub getFigureLocalPath {
  my $f = shift;
  my $projdir = shift;
  
  my $imgdir = ($projdir ? $projdir:$INPD).'/images';
  
  if (!$f->hasAttribute('src')) {
    &Error("Figure \"$f\" has no src target", "The source location must be specified by the SFM \\fig tag.");
    return '';
  }
  
  my $srcname = $f->getAttribute('src');
  if ($srcname !~ s/^\.*\/?images\///) {
    &Error("Figure \"$f\" src is not within the 'images' directory", "The source location must be within an 'images' directory.");
    return '';
  }
  
  # If an image exists in the project's image directory, don't use a CB_Common image
  if (-e "$imgdir/$srcname") {return "$imgdir/$srcname";}
  
  # $f may be a TEI node, and isChildrensBible() will error unless it's OSIS.
  # Projects with ARG_ChildrensBibleStyle=true also use the CB_Common images.
  if ( @{$XPC->findnodes('ancestor::osis:osis', $f)}[0] &&
       ( &isChildrensBible($f) || &conf('ARG_ChildrensBibleStyle') =~ /^true$/i )
     ) {
    if ($f->getAttribute('subType') eq 'x-text-image') {
      if ($srcname !~ /^(\d+)\.jpg$/) {return '';}
      my $num = sprintf("%03d", $1);
      my $imageP = &cbImages()->{$num};
      return ($imageP ? $imageP->{'file'}:"$MAININPD/../CB_Common/images/copyright/$num.jpg");
    }
    elsif (-e "$MAININPD/../CB_Common/images/ibt/$srcname") {
      return "$MAININPD/../CB_Common/images/ibt/$srcname";
    }
  }
  
  return "$imgdir/$srcname";
}

1;
