# Table functions. They run inside the database directory (after cd).
# A table "students" is two files:
#   students          the rows, one per line:      1:Ahmed:20
#   .students.meta    one line per column:         id:int:pk
# Day 1 / Day 2 / Day 3 in the comments = the lecture, then the slide title.

# prints an error and returns 1 if the table is not there
function table_exists {                # define a function (Day 3: Functions - Format)
    valid_name "$1"                    # check the name; $1 is the first argument (Day 2: Predefined Variables)
    if [ $? -eq 0 -a -f "$1" -a -f ".$1.meta" ]   # name is valid AND data file exists AND meta file exists; -a is and, -f is file existence (Day 2: Testing and logical operations)
    then
        return 0                       # the table is there (Day 3: Functions - return)
    fi
    echo "Table $1 does not exist"
    return 1                           # tell the caller it failed
}

# $1 = table, $2 = column number, $3 = field (1 name, 2 type, 3 pk)
function col_info {                    # reads one piece of information about one column
    awk -F: '{if (NR=='$2') print $'$3'}' ".$1.meta"   # -F: splits on colon; NR is the line number; print that field of that line (Day 1: Records and fields, AWK Examples)
}

# $1 = table. prints the number of the primary key column
function pk_number {
    awk -F: '{if ($3=="pk") print NR}' ".$1.meta"      # the meta line whose third field is pk; its line number is the column number (Day 1: AWK Conditional expressions, Relational Operators)
}

# $1 = table, $2 = primary key value. prints the line number of the row
function find_row {
    typeset pkn=$(pk_number "$1")      # typeset makes a local variable; $( ) stores the output of the function (Day 3: Functions, Substitutions)
    valid_value string "$2"            # refuse strange characters before using the value inside awk
    if [ $? -ne 0 ]                    # the value is not valid (Day 2: Predefined Variables $?, Integer Testing)
    then
        return 1                       # print nothing, so the caller sees "no row"
    fi
    awk -F: '{if ($'$pkn'=="'$2'") print NR}' "$1"     # print the line number where the primary key field equals the value (Day 1: AWK Relational Operators ==)
}

# create_table table pk_column  name type  name type ...
function create_table {                # Table menu item: Create Table
    typeset table=$1 pk=$2 found=0 flag   # local variables: table name, pk column, pk seen yet, pk mark (Day 3: Functions - typeset)
    valid_name "$table"                # check the table name
    if [ $? -ne 0 ]                    # the name is bad (Day 2: Integer Testing)
    then
        echo "Invalid table name: start with a letter or _ and use only letters, digits and _"
        return 1
    fi
    if [ -f "$table" ]                 # a file with this name already exists (Day 2: Testing - file existence)
    then
        echo "Table $table already exists"
        return 1
    fi
    shift 2                            # drop the first 2 arguments; now $1 $2 are the first column name and type (Day 3: The shift command)
    if [ $# -eq 0 ]                    # $# is the number of arguments left (Day 2: Predefined Variables)
    then
        echo "A table needs at least one column"
        return 1
    fi
    > ".$table.meta"                   # create an empty meta file by redirecting nothing into it (Day 1: Redirecting Standard Output)
    while [ $# -gt 0 ]                 # repeat while there are arguments left (Day 3: The while command, The shift command example)
    do
        valid_name "$1"                # $1 is the column name
        if [ $? -ne 0 ]                # the column name is bad
        then
            echo "Invalid column name: $1"
            rm ".$table.meta"          # remove the half written meta file
            return 1
        fi
        if [ "$2" != int -a "$2" != string ]   # $2 is the type; it is not int AND not string (Day 2: String Testing, logical -a)
        then
            echo "Invalid type for $1: use int or string"
            rm ".$table.meta"
            return 1
        fi
        if grep "^$1:" ".$table.meta" > /dev/null   # grep finds a line that starts with this column name; output is hidden (Day 1: Piping and Redirection, sed ^ pattern)
        then
            echo "Column $1 is repeated"
            rm ".$table.meta"
            return 1
        fi
        flag=""                        # empty variable: this column is not the primary key (Day 2: Local Variables)
        if [ "$1" = "$pk" ]            # this column is the primary key (Day 2: String Testing)
        then
            flag=pk                    # mark it
            found=1                    # remember that the primary key was found
        fi
        echo "$1:$2:$flag" >> ".$table.meta"   # append one line name:type:pk to the meta file (Day 1: Redirecting Standard Output >>)
        shift 2                        # move to the next name and type pair (Day 3: The shift command)
    done
    if [ $found -eq 0 ]                # the primary key name was not one of the columns (Day 2: Integer Testing)
    then
        echo "Primary key $pk is not one of the columns"
        rm ".$table.meta"
        return 1
    fi
    > "$table"                         # create the empty data file (Day 1: Redirecting Standard Output)
    echo "Table $table created"
}

function list_tables {                 # Table menu item: List Tables
    if [ -z "$(ls)" ]                  # ls prints nothing when there are no tables; meta files are hidden because they start with a dot (Day 2: String Testing -z, Day 3: Substitutions)
    then
        echo "No tables yet"
    else
        ls                             # each file name is a table
    fi
}

function drop_table {                  # Table menu item: Drop Table
    table_exists "$1"                  # prints the error itself if it is missing
    if [ $? -ne 0 ]
    then
        return 1
    fi
    rm "$1" ".$1.meta"                 # remove the data file and the meta file
    echo "Table $1 dropped"
}

# insert_row table value1 value2 ...
function insert_row {                  # Table menu item: Insert into Table
    typeset table=$1 row="" i=1 pkn name type   # local variables; i counts the columns (Day 3: Functions - typeset)
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    shift                              # drop the table name; the arguments are now only the values (Day 3: The shift command)
    if [ $# -ne $(wc -l < ".$table.meta") ]   # number of values must equal number of lines in meta = number of columns (Day 1: wc -l, Redirecting Standard Input)
    then
        echo "Wrong number of values"
        return 1
    fi
    pkn=$(pk_number "$table")          # which column is the primary key (Day 3: Substitutions)
    while [ $# -gt 0 ]                 # one loop turn per value (Day 3: The while command)
    do
        name=$(col_info "$table" $i 1) # name of column number i
        type=$(col_info "$table" $i 2) # datatype of column number i
        valid_value $type "$1"         # project hint: check the datatype in insert
        if [ $? -ne 0 ]                # the value does not fit the type
        then
            echo "Invalid value for $name: it must be $type (no spaces or special characters)"
            return 1
        fi
        if [ $i -eq $pkn -a -n "$(find_row "$table" "$1")" ]   # this is the pk column AND a row with this value was found; -n is true when not empty (Day 2: Testing and logical operations)
        then
            echo "Primary key $1 already exists"   # project hint: check the primary key in insert
            return 1
        fi
        if [ $i -eq 1 ]                # first value: the row starts with it (Day 2: Integer Testing)
        then
            row=$1
        else
            row="$row:$1"              # later values: add a colon then the value (Day 2: Local Variables, quoting)
        fi
        let i=$i+1                     # next column number (Day 2: Arithmetic - let)
        shift                          # next value (Day 3: The shift command)
    done
    echo "$row" >> "$table"            # append the finished row to the data file (Day 1: Redirecting Standard Output >>)
    echo "Row inserted"
}

# select_rows table            all rows
# select_rows table value      the row with that primary key
function select_rows {                 # Table menu item: Select From Table
    typeset table=$1 n                 # n will hold the line number of the row
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    if [ -n "$2" ]                     # a primary key value was given (Day 2: String Testing -n)
    then
        n=$(find_row "$table" "$2")    # line number of that row (Day 3: Substitutions)
        if [ -z "$n" ]                 # empty means no such row (Day 2: String Testing -z)
        then
            echo "No row with primary key $2"
            return 1
        fi
    fi
    echo $(awk -F: '{print $1}' ".$table.meta") | sed 's/ / | /g'   # header: awk prints the column names, echo puts them on one line, sed puts | between them (Day 1: AWK Examples, pipe, sed substitute)
    echo "------------------------------------------------"
    if [ -n "$2" ]                     # one row was asked for
    then
        sed -n "${n}p" "$table" | sed 's/:/ | /g'   # -n with p prints only line n, then every colon becomes | (Day 1: sed Examples)
    else
        sed 's/:/ | /g' "$table"       # print every row with | instead of colon (Day 1: sed substitute with g)
        echo "($(wc -l < "$table") rows)"   # count the rows (Day 1: wc -l)
    fi
}

# delete_row table pk_value
function delete_row {                  # Table menu item: Delete From Table
    typeset table=$1 n
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    n=$(find_row "$table" "$2")        # line number of the row to delete
    if [ -z "$n" ]                     # no such row
    then
        echo "No row with primary key $2"
        return 1
    fi
    sed "${n}d" "$table" > ".$table.tmp"   # d deletes line n; sed does not change the file, so the output is saved in a temp file (Day 1: What is sed?, sed delete Examples)
    mv ".$table.tmp" "$table"          # the temp file replaces the table
    echo "Row deleted"
}

# update_row table pk_value column new_value
function update_row {                  # Table menu item: Update Table
    typeset table=$1 col=$3 value=$4 n c other   # n = line number of the row, c = number of the column (Day 3: Functions - typeset)
    table_exists "$table"
    if [ $? -ne 0 ]
    then
        return 1
    fi
    n=$(find_row "$table" "$2")        # line number of the row to change
    if [ -z "$n" ]                     # no such row
    then
        echo "No row with primary key $2"
        return 1
    fi
    c=""                               # column number, empty until it is found
    valid_name "$col"                  # refuse strange characters before using the name inside awk
    if [ $? -eq 0 ]
    then
        c=$(awk -F: '{if ($1=="'$col'") print NR}' ".$table.meta")   # the meta line whose first field is the column name (Day 1: AWK Conditional expressions)
    fi
    if [ -z "$c" ]                     # the column was not found (Day 2: String Testing -z)
    then
        echo "Column $col does not exist"
        return 1
    fi
    valid_value $(col_info "$table" $c 2) "$value"   # project hint: check the datatype in update
    if [ $? -ne 0 ]
    then
        echo "Invalid value for $col: it must be $(col_info "$table" $c 2) (no spaces or special characters)"
        return 1
    fi
    if [ $c -eq $(pk_number "$table") ]   # the column being changed is the primary key
    then
        other=$(find_row "$table" "$value")   # is the new value already used by a row?
        if [ -n "$other" -a "$other" != "$n" ]   # used, and by a different row (Day 2: Testing and logical operations)
        then
            echo "Primary key $value already exists"
            return 1
        fi
    fi
    # copy the file; in row n rebuild the line with the new value in field c
    awk -F: '{
        if (NR=='$n') {                                  # this is the row to change (Day 1: AWK Conditional expressions, NR)
            line=""                                      # start with an empty line
            for (i=1; i<=NF; i++) {                      # go over every field; NF is the number of fields (Day 1: AWK Loops)
                if (i=='$c') field="'$value'"; else field=$i     # the new value for column c, the old field otherwise
                if (i==1) line=field; else line=line":"field     # join the fields again with a colon
            }
            print line                                   # print the rebuilt row
        } else
            print $0                                     # every other row is printed unchanged; $0 is the whole record (Day 1: Records and fields)
    }' "$table" > ".$table.tmp"        # save the output in a temp file (Day 1: Redirecting Standard Output)
    mv ".$table.tmp" "$table"          # the temp file replaces the table
    echo "Row updated"
}

# $1 = database name. the screen shown after Connect
function table_menu {
    typeset table pk count i value col # local variables used by the menu (Day 3: Functions - typeset)
    # the select loop is left with break after every choice,
    # so the while loop starts it again and the menu is shown again
    while true                         # loop forever until a break (Day 3: The while command, The break command)
    do
    PS3="[$1] > "                      # the select prompt shows the database name (Day 3: The select command and Menus)
    select choice in "Create Table" "List Tables" "Drop Table" "Insert into Table" "Select From Table" "Delete From Table" "Update Table" "Back"   # numbered menu (Day 3: select)
    do
        case $choice in                # decide what to do with the picked item (Day 3: The case command)
        "Create Table")                # the user picked 1
            echo "Table name:"
            read table                 # put the answer in the variable table (Day 2: Reading User Input)
            echo "Number of columns:"
            read count
            valid_int "$count"         # the count must be a number
            if [ $? -ne 0 ]
            then
                echo "Not a number"
                break                  # leave select; the while loop shows the menu again (Day 3: The break command)
            fi
            cols=()                    # empty array that will hold name type name type ... (Day 3: Arrays)
            i=1                        # column counter (Day 2: Local Variables)
            while [ $i -le $count ]    # repeat once per column; -le is less or equal (Day 3: The while command, Day 2: Integer Testing)
            do
                echo "Column $i name:"
                read col
                echo "Column $i type (int or string):"   # project hint: ask about column datatypes
                read value
                cols[${#cols[@]}]=$col     # ${#cols[@]} is the number of elements, so this adds at the end (Day 3: Arrays - Examples)
                cols[${#cols[@]}]=$value   # add the type after the name
                let i=$i+1             # next column (Day 2: Arithmetic - let)
            done
            echo "Primary key column name:"   # project hint: ask about the primary key
            read pk
            create_table "$table" "$pk" "${cols[@]}"   # ${cols[@]} gives all the array elements as arguments (Day 3: Arrays - Examples)
            ;;                         # end of this case branch (Day 3: The case command)
        "List Tables")                 # the user picked 2
            list_tables
            ;;
        "Drop Table")                  # the user picked 3
            echo "Table name:"
            read table
            drop_table "$table"
            ;;
        "Insert into Table")           # the user picked 4
            echo "Table name:"
            read table
            table_exists "$table"      # check before asking for the values
            if [ $? -ne 0 ]
            then
                break                  # back to the menu (Day 3: The break command)
            fi
            count=$(wc -l < ".$table.meta")   # number of columns = number of lines in the meta file (Day 1: wc -l, Day 3: Substitutions)
            cols=()                    # empty array that will hold the values (Day 3: Arrays)
            i=1
            while [ $i -le $count ]    # ask for one value per column (Day 3: The while command)
            do
                echo "$(col_info "$table" $i 1) ($(col_info "$table" $i 2)):"   # show the column name and its type, for example id (int):
                read value
                cols[${#cols[@]}]=$value   # add the value at the end of the array (Day 3: Arrays)
                let i=$i+1             # next column (Day 2: Arithmetic - let)
            done
            insert_row "$table" "${cols[@]}"   # pass all the values as arguments (Day 3: Arrays)
            ;;
        "Select From Table")           # the user picked 5
            echo "Table name:"
            read table
            echo "Primary key value (press Enter for all rows):"
            read value                 # empty answer means all rows (Day 2: Reading User Input)
            select_rows "$table" "$value"
            ;;
        "Delete From Table")           # the user picked 6
            echo "Table name:"
            read table
            echo "Primary key value of the row to delete:"
            read value
            delete_row "$table" "$value"
            ;;
        "Update Table")                # the user picked 7
            echo "Table name:"
            read table
            echo "Primary key value of the row to update:"
            read pk
            echo "Column to change:"
            read col
            echo "New value:"
            read value
            update_row "$table" "$pk" "$col" "$value"   # four arguments: $1 $2 $3 $4 inside the function (Day 2: Predefined Variables)
            ;;
        "Back")                        # the user picked 8
            break 2                    # leave 2 loops: select and while, so connect_db continues and goes back (Day 3: Example for Nested Loops)
            ;;
        *)                             # anything that is not in the menu (Day 3: The case command)
            echo "$REPLY is not one of the choices, try again"   # REPLY holds what the user typed (Day 3: select and Menus)
            ;;
        esac
        break                          # leave select so while shows the menu again (Day 3: The break command)
    done
    # select fails only when the input is closed (Control-d)
    if [ $? -ne 0 ]                    # return code of select is not 0 (Day 2: Predefined Variables $?)
    then
        break                          # stop the while loop
    fi
    done
}
