% Copyright (C) 2017 Antonin Houska
%
% This file is part of MetaPostgres.
%
% MetaPostgres is free software: you can redistribute it and/or modify it
% under the terms of the GNU General Public License as published by the Free
% Software Foundation, either version 3 of the License, or (at your option)
% any later version.
%
% MetaPostgres is distributed in the hope that it will be useful, but WITHOUT
% ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or
% FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for
% more details.
%
% You should have received a copy of the GNU General Public License along
% with MetaPostgres. If not, see <http://www.gnu.org/licenses/>.

numeric metapg.picturewidth;
numeric metapg.maxpicturewidth;
numeric metapg.scalefactor;

% The -s command line option seems to ignore these variable. (Useful for PNG
% output.)
hppp := 0.2;
vppp := 0.2;
outputformatoptions := "format=rgb";


% If picture width exceeds this, the whole picture is scaled down so that the
% width (excluding the outermost line) equals to this value. However scaling
% does not affect thickness of lines / dashes.
%
% TODO Tune this so that it matches the PDF output.
metapg.maxpicturewidth := 5.5in;

% Accept color in the form of 3 hexadecimal numbers.
def hexrgbcolor(text r)(text g)(text b) =
  (hex r / 255, hex g / 255, hex b / 255)
enddef;


string setfntstr, fntsize, setfntstrbig, fntsizebig, setfntstrsmall,
  setfntstrdescr;

% Normal labels
setfntstr := "\font\fntname = cmtt12 \fntname ";
fntsize := "12pt";

% Big labels
setfntstrbig := "\font\fntname = cmss17 \fntname ";
fntsizebig := "17pt";

% Small labels
setfntstrsmall := "\font\fntname = cmtt10 \fntname ";

% Descriptions.
setfntstrdescr := "\font\fntname = cmss17 \fntname ";

% Maximum distance from letter baseline to the bottom of the containing vbox.
% Must include maximum depth of the font (not sure if font specifies this
% value explicitly) + space between the letter and the lower edge of the
% box. But it must not be to high, else the vbox will exceed the "vboxsize"
% value for some letters, causing their baselines to be misaligned.
%
% TODO Introduce variable for each font size.
numeric vboxdpth, vboxdpthbig;

vboxdpth := 3pt;
vboxdpthbig := 1pt;

string texstr;
picture texpic;

% Although the labels will be in separate boxes, we need baseline of them all
% to have the same y coordinate within the box. That is achieved by adding the
% appropriate \vskip below each letter.
%
% "bp" seems to be the output unit length of "decimal" operator.
def gettexstr(text t) =
  (setfntstr & "\newdimen\dpth\dpth=" & decimal vboxdpth & "bp\setbox0=\hbox{" &  t &
    "}\advance\dpth-\dp0\vbox to " & fntsize & "{\vfil\box0\vskip\dpth}")
enddef;

def gettexstrbig(text t) =
  (setfntstrbig & "\newdimen\dpth\dpth=" & decimal vboxdpthbig & "bp\setbox0=\hbox{" &  t &
    "}\advance\dpth-\dp0\vbox to " & fntsizebig & "{\vfil\box0\vskip\dpth}")
enddef;

% This one is usually used for multi-line labels, so we do not deal with box
% depth.
def gettexstrsmall(text t) =
  (setfntstrsmall  &  t)
enddef;

picture label[];
% Corners of the description bounding boxes.
pair label[].ll, label[].lr, label[].ur, label[].ul;
% The middle of the lower, left, upper and right edges.
pair label[].lower, label[].left, label[].upper, label[].right;
% Only text, w/o bounding box?
boolean label[].textonly;
% A hack to misuse the label to draw a rectangle.
boolean label[].notext;

numeric curlabel;
curlabel := -1;

numeric labelborderx, labelbordery, labeldpth;

% Space between label and the surrounding line.
labelborderx := 6pt;
labelbordery := 4pt;

% The value is estimated rather than typographically correct.
labeldpth := 2pt;

color labelbgcolor;
labelbgcolor := hexrgbcolor("FF")("E3")("B2");

def createlabelbig(text t) =
  curlabel := incr(curlabel);
  %label[curlabel] := TEX (setfntstrdescr & t);
  label[curlabel] := TEX gettexstrbig(t);;
  label[curlabel].textonly := false;
  label[curlabel].notext := false;
enddef;

def createlabel(text t) =
  curlabel := incr(curlabel);
  %label[curlabel] := TEX (setfntstrdescr & t);
  label[curlabel] := TEX gettexstr(t);;
  label[curlabel].textonly := false;
  label[curlabel].notext := false;
enddef;


% Add equations to a label bounding box so that label picture can be put into
% it. (The equations only involve corners of the picture. User is responsible
% for positioning the whole label within the picture.)
def finalizelabels =
  numeric i;

  for i=0 upto curlabel:
    label[i].ur = label[i].ul +
      (xpart(lrcorner label[i] - llcorner label[i]) + 2labelborderx, 0);
    label[i].lr = label[i].ur -
      (0, ypart(ulcorner label[i] - llcorner label[i]) + 2labelbordery + labeldpth);
    label[i].ll = (xpart label[i].ul, ypart label[i].lr);

    label[i].left = .5(label[i].ll + label[i].ul);
    label[i].right = .5(label[i].lr + label[i].ur);
    label[i].upper = .5(label[i].ul + label[i].ur);
    label[i].lower = .5(label[i].ll + label[i].lr);
  endfor;
enddef;

def drawlabel(text i) =
  % TODO Introduce a separate pen for labels.
  pickup arrowpen;

  if not label[i].textonly:
    % Fill the area.
    fill label[i].ll--label[i].lr--label[i].ur--label[i].ul--cycle withcolor labelbgcolor;
  fi;

  if not label[i].textonly:
    % Draw the bounding box.
    draw label[i].ll--label[i].ul--label[i].ur--label[i].lr--cycle;
  fi;

  if not label[i].notext:
    draw label[i] shifted (
	% First, find the middle point of the lower edge ...
	(label[i].ll + label[i].lr) / 2 -
	% ... then shift the lower left corner of the letter horizontally ...
	(lrcorner label[i] - llcorner label[i]) / 2 +
	% ... and move the text upwards vertically.
	  (0, labelbordery + labeldpth));
  fi;
enddef;


% Put label "l" (in a form of picture) into its box, centered both
% horizontally and vertically.
def drawlabels =
  numeric i;

  for i=0 upto curlabel:
    drawlabel(i);
  endfor;
enddef;

% Explicit bounding box is useful if the picture contains multiple objects and
% computescalefactor() is needed.
pair	metapg.bbox.ll, metapg.bbox.ul, metapg.bbox.ur, metapg.bbox.lr;

% This dimension ensures that no valid line exceeds the picture border, even
% though it's very thick.
numeric pictureborder;
pictureborder := 4pt;

% Derive the bounding box from south-west and north-east corners.
%
% XXX If another pair of corners seems useful for some pictures, make the name
% of this macro more specific and define additional one.
def initboundingbox(text _ll, _ur) =
  metapg.bbox.ll := _ll - (pictureborder, pictureborder);
  metapg.bbox.ur := _ur + (pictureborder, pictureborder);

  metapg.bbox.lr := (xpart metapg.bbox.ur, ypart metapg.bbox.ll);
  metapg.bbox.ul := (xpart metapg.bbox.ll, ypart metapg.bbox.ur);
enddef;

% The actual box is not too useful as such, but by drawing it in the
% background color we ensure that nothing of the picture is lost --- see the
% comment on pictureborder above. In particular, missing part (half?) of line
% was observed while using the picture in PDF document.
def drawboundingbox =
  draw metapg.bbox.ul--metapg.bbox.ur--metapg.bbox.lr--metapg.bbox.ll--cycle
    withpen pencircle withcolor black;
enddef;

def drawboundingboxwhite =
  draw metapg.bbox.ul--metapg.bbox.ur--metapg.bbox.lr--metapg.bbox.ll--cycle
    withpen pencircle withcolor white;
enddef;

% The scalefactor is used to keep thickness of lines if the whole picture gets
% scaled down in order to fit metapg.maxpicturewidth. This macro should be
% followed by statement like this for each pen used:
def computescalefactor(text bbox) =
  metapg.picturewidth := xpart bbox.lr - xpart bbox.ll;
  if metapg.picturewidth > metapg.maxpicturewidth:
    metapg.scalefactor :=  metapg.maxpicturewidth / metapg.picturewidth;
  else:
    metapg.scalefactor := 1;
  fi
enddef;

% Adjust the picture size per 'finalscale' variable, which should be specified
% on command line.
def fixpicturewidth =
  if finalscale = 0:
    finalscale := 100;
  fi;

  if metapg.scalefactor < 1:
    finalscale := finalscale * metapg.scalefactor;
  fi;

  currentpicture := currentpicture scaled (finalscale / 100);
enddef;
