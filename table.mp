% Space between objects (table, WAL, ...).
numeric objspacing;
objspacing := 24pt;

numeric tbcellspacingx, tbcellheight, tbrowspacing, tbborder;

% The minimum space between text and cell border.
tbcellspacingx := 6pt;

% Space between the bottom edge of cell and that of the label text.
tbcellspacingy := 2pt;

% Cell height.
tbcellheight := 18pt;

% Vertical space between rows.
tbrowspacing := 12pt;

numeric	table[].nrows, table[].ncols;

boolean table[].has_header;
% Header fields - only defined it has_header is true.
picture table[].hdr[];

% Cell contents.
picture table[].row[].col[];

% Space between table rows and the outer edge of the table.
tbborder := 8pt;

% Corners of the table bounding box respectively.
pair table[].ll, table[].lr, table[].ur, table[].ul;

% The middle of the lower, left, upper and right edges.
pair table[].lower, table[].left, table[].upper, table[].right;

% Is the table only a placeholder/
boolean table[].hidden;

% Vertical distance of the lower edge of a row from the lower edge of the last
% row.
numeric table[].row[].off;

% Is particular row highlighted?
boolean table[].row[].highlighted;

% Is the row hidden?
boolean table[].row[].hidden;

% The middle of the lower, left, upper and right edges.
pair table[].row[].lower, table[].row[].left, table[].row[].upper,
  table[].row[].right;

% Per-column alignment (l = left, c = center, r = right).
string table[].align[];

% Per-column width.
numeric table[].width[];

% Total width of table row.
numeric table[].rowwidth;

numeric curtable, currentcolumn;
curtable := -1;

% SQL commands.
picture cmd[];
% Bounding boxes of the commands.
pair cmd[].ll, cmd[].lr, cmd[].ur, cmd[].ul;
% The middle of the lower, left, upper and right edges.
pair cmd[].lower, cmd[].left, cmd[].upper, cmd[].right;

numeric curcmd;
curcmd := -1;

numeric i, j, k;

pen tablepen, arrowpen;
% TODO Move these to common.mp.
numeric tablepenwidth, arrowpenwidth;
tablepenwidth := 2;
arrowpenwidth := 1;

color tablebgcolor, tablehdrbgcolor, tuplecolor, tuplecolorhigh,
  tablelblcolor, walbgcolor, walrecbgcolor, cmdbgcolor;

  % Colors taken from https://sronpersonalpages.nl/~pault/
  % ("Muted qualitative, Fig. 4")
tablebgcolor := hexrgbcolor("99")("77")("00");
tablehdrbgcolor := hexrgbcolor("FF")("E3")("B2");
tuplecolor := hexrgbcolor("EE")("CC")("66");
%tuplecolorhigh := hexrgbcolor("C2")("AD")("94");
tuplecolorhigh := hexrgbcolor("66")("99")("CC");
tablelblcolor := hexrgbcolor("C2")("AA")("6C");
walbgcolor := hexrgbcolor("C4")("C4")("C4");
walrecbgcolor := hexrgbcolor("F9")("B2")("B2");
cmdbgcolor := hexrgbcolor("C0")("FC")("C0");

% Individual WAL records.
numeric curwalrec;
pair walrecords[].ll, walrecords[].lr, walrecords[].ur, walrecords[].ul;
% The middle of the upper and lower edge.
pair walrecords[].upper, walrecords[].lower;
picture walrecords[];
pair wal.lower, wal.upper, wal.left, wal.right;

% Bounding box for WAL as whole.
pair wal.ll, wal.lr, wal.ur, wal.ul;

curwalrec := -1;

def adjustpens =
  % tablepen := pencircle scaled (tablepenwidth / metapg.scalefactor);
  % arrowpen := pencircle scaled (arrowpenwidth / metapg.scalefactor);

  % The scaling above does not work as expected, it makes the lines too thin.
  tablepen := pencircle scaled tablepenwidth;
  arrowpen := pencircle scaled arrowpenwidth;
enddef;

def createtable(expr _nrows, _ncols) =
  % Increment before we use the new value because the macros called following
  % this will need the value too.
  curtable := incr(curtable);
  table[curtable].nrows := _nrows;
  table[curtable].ncols := _ncols;
  currentcolumn := 0;

  for i=0 upto table[curtable].nrows - 1:
    table[curtable].row[i].highlighted = false;
    table[curtable].row[i].hidden = false;
  endfor

  table[curtable].hidden := false;
  table[curtable].has_header := false;
enddef;

def setheader(expr _col, h) =
  table[curtable].hdr[_col] := TEX gettexstr(h);
  table[curtable].has_header := true;
enddef;

def setcolalignments(text t) =
  i := 0;

  forsuffixes a=t:
    table[curtable].align[i] := str a;
    i := incr(i);
  endfor;
enddef;

def setcolumn(expr _row, _col, l) =
  table[curtable].row[_row].col[_col] := TEX gettexstr(l);
enddef;

numeric cellwidth, cellwidthmax;

def finalizetables =
  numeric	firstrowoff;

  for i=0 upto curtable:
    table[i].rowwidth := 0;

    % Find out the maximum width of each column.
    for j=0 upto table[i].ncols - 1:
      table[i].width[j] := 0;
      cellwidthmax := 0;

      for k=0 upto table[i].nrows - 1:
	if known table[i].row[k].col[j]:
	  cellwidth := xpart (lrcorner table[i].row[k].col[j] -
	      llcorner table[i].row[k].col[j]);
	else:
	  cellwidth := 0;
	fi;

	cellwidthmax := max(cellwidthmax, cellwidth);
      endfor;

      table[i].width[j] := cellwidthmax + 2tbcellspacingx;
      table[i].rowwidth := table[i].rowwidth + table[i].width[j];
    endfor;

    % Define equations for rows.
    for j=0 upto table[i].nrows - 1:
      if j < (table[i].nrows - 1):
	table[i].row[j].off = table[i].row[j + 1].off + tbcellheight +
	  tbrowspacing;
      else:
	table[i].row[j].off = 0;
      fi;

      % Here we're looking for the middle of the user data frame.
      table[i].row[j].lower = (xpart table[i].ll + tbborder +
	  table[i].rowwidth / 2,
	  ypart table[i].ll + tbborder + table[i].row[j].off);
      table[i].row[j].upper = table[i].row[j].lower + (0, tbcellheight);
      table[i].row[j].left = .5(table[i].row[j].lower + table[i].row[j].upper) -
	(table[i].rowwidth / 2, 0);
      table[i].row[j].right = .5(table[i].row[j].lower + table[i].row[j].upper) +
	(table[i].rowwidth / 2, 0);
    endfor;

    % Equations for the outer box.
    table[i].lr = table[i].ll + (table[i].rowwidth + 2tbborder, 0);

    firstrowoff := table[i].row[0].off;
    if table[i].has_header:
      firstrowoff := firstrowoff + tbcellheight + tbrowspacing;
    fi;
    table[i].ul = table[i].ll + (0, firstrowoff + tbcellheight +
	2tbborder);

    xpart table[i].ur = xpart table[i].lr;
    ypart table[i].ur = ypart table[i].ul;

    % Middle points of edges.
    table[i].lower = 0.5[table[i].lr, table[i].ll];
    table[i].upper = 0.5[table[i].ur, table[i].ul];
    table[i].right = 0.5[table[i].lr, table[i].ur];
    table[i].left = 0.5[table[i].ll, table[i].ul];
  endfor;
enddef;

def drawtable(text i) =
  pair cell_ll, cell_lr, cell_llnext;
  numeric rowwidth, cellwidth, cell_l, cell_width, text_width;
  picture celltext;
  pair	cellshift;
  numeric cellshiftx;
  path	pth;
  numeric hdroff;

  if not table[i].hidden:
    % Bounding box of the table.
    pth := table[i].ll--table[i].ul--table[i].ur--table[i].lr--
      cycle;
    draw pth;
    fill pth withcolor tablebgcolor;

    rowwidth := 0;
    for j=0 upto table[i].ncols - 1:
      rowwidth := rowwidth + table[i].width[j];
    endfor;

    for j=0 upto table[i].nrows - 1:
      % TODO Use the .left, .upper, .right and .lower fields of rows.
      %
      % Lower-left corner of the current cell.
      cell_ll := table[i].ll +
	(tbborder, tbborder + table[i].row[j].off);

      for k=0 upto table[i].ncols - 1:
	cellwidth := table[i].width[k];
	cell_llnext := cell_ll + (cellwidth, 0);

	if not table[i].row[j].hidden:
	  pth := cell_ll--cell_llnext--cell_llnext + (0, tbcellheight)--
	    cell_ll + (0, tbcellheight)--cycle;
	  draw pth;

	  if table[i].row[j].highlighted:
	    fill pth withcolor tuplecolorhigh;
	  else:
	    fill pth withcolor tuplecolor;
	  fi;
	fi;

	cell_ll := cell_llnext;
      endfor;
    endfor;

    % Header.
    if table[i].has_header:
      hdroff := table[i].row[0].off + tbcellheight + tbrowspacing;
      cell_ll := table[i].ll + (tbborder, tbborder + hdroff);

      for j=0 upto table[i].ncols - 1:
	cellwidth := table[i].width[j];
	cell_llnext := cell_ll + (cellwidth, 0);
	pth := cell_ll--cell_llnext--cell_llnext + (0, tbcellheight)--
	  cell_ll + (0, tbcellheight)--cycle;
	draw pth;
	fill pth withcolor tablehdrbgcolor;
	cell_ll := cell_llnext;
      endfor;
    fi;

    % Labels. First regular rows.
    for j=0 upto table[i].nrows - 1:
      % Left edge of the current cell.
      cell_l := xpart table[i].ll + tbborder;

      for k=0 upto table[i].ncols - 1:
	cell_width := table[i].width[k];

	if known table[i].row[j].col[k] and not table[i].row[j].hidden:
	  celltext := table[i].row[j].col[k];
	  text_width := xpart (lrcorner celltext - llcorner celltext);

	  if (table[i].align[k] = "c"):
	    cellshiftx := cell_l + .5(cell_width - text_width);
	  elseif table[i].align[k] = "l":
	    cellshiftx := cell_l + tbcellspacingx;
	  else:
	    % The text should be right-aligned..
	    cellshiftx := cell_l + (cell_width - text_width - tbcellspacingx);
	  fi;

	  cellshift := (cellshiftx,
	      ypart table[i].ll + tbborder + table[i].row[j].off +
	      tbcellspacingy);
	  draw celltext shifted cellshift;
	fi;
	cell_l := cell_l + cell_width;
      endfor;
    endfor;

    % Header fields.
    if table[i].has_header:
      cell_l := xpart table[i].ll + tbborder;
      for j=0 upto table[i].ncols - 1:
	celltext := table[i].hdr[j];
	cell_width := table[i].width[j];
	text_width := xpart (lrcorner celltext - llcorner celltext);
	% Header fields are centered.
	cellshiftx := cell_l + .5(cell_width - text_width);
	cellshift := (cellshiftx,
	    ypart table[i].ll + tbborder + hdroff + tbcellspacingy);
	draw celltext shifted cellshift;
	cell_l := cell_l + cell_width;
      endfor;
    fi;
  fi;
enddef;

def drawtables =
  pickup tablepen;

  for i=0 upto curtable:
    drawtable(i);
  endfor;
enddef;

def createwalrecord(text t) =
  curwalrec := incr(curwalrec);
  %walrecords[curwalrec] := TEX gettexstr(l);
  walrecords[curwalrec] := TEX (setfntstr & t);
enddef;

def finalizewal =
  numeric cellwidth, cellheight, cellheightmax;

  cellheightmax := 0;
  for i=0 upto curwalrec:
    cellwidth := xpart(lrcorner walrecords[i] - llcorner walrecords[i]) + 2tbcellspacingx;
    cellheight := ypart(urcorner walrecords[i] - lrcorner walrecords[i]) + 2tbcellspacingy;
    cellheightmax := max(cellheightmax, cellheight);
    walrecords[i].ul + (cellwidth, 0) = walrecords[i].ur;
    walrecords[i].ll + (cellwidth, 0) = walrecords[i].lr;
    walrecords[i].ll + (0, cellheight) = walrecords[i].ul;
    walrecords[i].lr + (0, cellheight) = walrecords[i].ur;
    ypart (wal.ul - walrecords[i].ul) = ypart (walrecords[i].ll - wal.ll);
    walrecords[i].upper = .5(walrecords[i].ul + walrecords[i].ur);
    walrecords[i].lower = .5(walrecords[i].ll + walrecords[i].lr);
  endfor;

  wal.ll = wal.ul - (0, cellheightmax + 2tbborder);
  wal.lr = wal.ur - (0, cellheightmax + 2tbborder);
  ypart wal.lr = ypart wal.ll;
  wal.lower = .5(wal.ll + wal.lr);
  wal.upper = .5(wal.ul + wal.ur);
  wal.left = .5(wal.ll + wal.ul);
  wal.right = .5(wal.lr + wal.ur);
enddef;

def drawwal =
  path	pth;
  picture rectext;
  pair	rectextshift;
  picture wallabel;
  wallabel := TEX gettexstrbig("WAL");

  % Lower-left corner of the wallabel picture.
  pair wallblshift;

  % Draw the WAL stream.
  pth := wal.ul--wal.ur--wal.lr--wal.ll--cycle;
  draw pth;
  fill pth withcolor walbgcolor;

  % Draw the individual WAL records.
  for i=0 upto curwalrec:
    pth := walrecords[i].ul--walrecords[i].ur--walrecords[i].lr--walrecords[i].ll--cycle;
    draw pth;
    fill pth withcolor walrecbgcolor;
    % Label
    rectext := walrecords[i];
    rectextshift := walrecords[i].ll + (tbcellspacingx, tbcellspacingy);
    draw rectext shifted rectextshift;
  endfor;

  % The WAL label is vertically in the middle of the rectangle. Horizontally,
  % it's just shifted by a constant.
  wallblshift := .5(wal.ul + wal.ll) - .5(ulcorner wallabel - llcorner wallabel)
    + (tbcellspacingx, 0);
  draw wallabel shifted wallblshift;
enddef;

% Note that a single command can span multiple lines. It's easier to expect
% TeX source here than to insert line separators into the TeX source file.
def createcmd(text t) =
  curcmd := incr(curcmd);
  cmd[curcmd] := TEX (setfntstr & t);
enddef;

def finalizecmds =
  for i=0 upto curcmd:
    cmd[i].ll + ulcorner cmd[i] - llcorner cmd[i] + (0, 2tbcellspacingy) = cmd[i].ul;
    cmd[i].ll + lrcorner cmd[i] - llcorner cmd[i] + (2tbcellspacingx, 0) = cmd[i].lr;
    xpart cmd[i].ur = xpart cmd[i].lr;
    ypart cmd[i].ur = ypart cmd[i].ul;

    cmd[i].left = .5(cmd[i].ll + cmd[i].ul);
    cmd[i].right = .5(cmd[i].lr + cmd[i].ur);
    cmd[i].lower = .5(cmd[i].ll + cmd[i].lr);
    cmd[i].upper = .5(cmd[i].ul + cmd[i].ur);
  endfor;
enddef;

def drawcmd(text i) =
  path	pth;

  pth := cmd[i].ll--cmd[i].ul--cmd[i].ur--cmd[i].lr--cycle;
  draw pth;
  fill pth withcolor cmdbgcolor;
  draw cmd[i] shifted (cmd[i].ll + (tbcellspacingx, tbcellspacingy));
enddef;

def drawcmds =
  pickup tablepen;
  for i=0 upto curcmd:
    drawcmd(i);
  endfor;
enddef;
