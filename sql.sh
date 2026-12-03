# SQL mode (the project bonus). It reads SQL statements and calls the same
# functions that the menus use, so all the checks stay in db.sh and table.sh.
# Day 1 / Day 2 / Day 3 in the comments = the lecture, then the slide title.
#
# Supported statements (one per line, keywords all upper or all lower case):
#   CREATE DATABASE school;            SHOW DATABASES;
#   USE school;                        DROP DATABASE school;
#   CREATE TABLE students (id int primary key, name string);
#   SHOW TABLES;                       DROP TABLE students;
#   INSERT INTO students VALUES (1, Ahmed);
#   SELECT * FROM students;            SELECT * FROM students WHERE id = 1;
#   DELETE FROM students WHERE id = 1;
#   UPDATE students SET name = Ali WHERE id = 1;

current_db=""                          # the database chosen with USE; empty means none yet (Day 2: Local Variables)

# checks the WHERE part. $1 = table, $2 = the word WHERE, $3 = the column after it
function check_where {                 # define a function (Day 3: Functions - Format)
    table_exists "$1"                  # prints the error itself if the table is missing
    if [ $? -ne 0 ]                    # the table is not there (Day 2: Predefined Variables $?, Integer Testing)
    then
        return 1                       # stop here (Day 3: Functions - return)
    fi
    if [ "$2" != WHERE -a "$2" != where ]   # the word is not WHERE and not where (Day 2: String Testing, logical -a)
    then
        echo "Syntax error: expected WHERE primary_key = value"
        return 1
    fi
    if [ "$3" != "$(col_info "$1" $(pk_number "$1") 1)" ]   # the column must be the name of the primary key column (Day 3: Substitutions)
    then
        echo "WHERE works only on the primary key column"
        return 1
    fi
    return 0                           # the WHERE part is good
}

# $1 = one SQL statement
function run_sql {
    typeset line table pk col          # local variables (Day 3: Functions - typeset)
    line=$(echo "$1" | sed -e 's/;//g' -e 's/[(),=]/ /g' -e 's/\*/ all /g' -e "s/'//g" -e 's/"//g')   # clean the line: remove ; and quotes, turn ( ) , = into spaces, turn * into the word all (Day 1: sed substitute, multi command -e)
    set -- $line                       # split the line into words: they become $1 $2 $3 ... (Day 2: Predefined Variables - Examples, set)
    if [ $# -eq 0 ]                    # $# is the number of words; an empty line does nothing (Day 2: Predefined Variables)
    then
        return 0
    fi
    case "$1 $2" in                    # look at the first two words (Day 3: The case command)
    "CREATE DATABASE"|"create database")   # | means or between two patterns (Day 3: The until command example)
        create_db "$3"                 # same function as the main menu
        ;;
    "SHOW DATABASES"|"show databases")
        list_dbs
        ;;
    "DROP DATABASE"|"drop database")
        drop_db "$3"
        if [ "$3" = "$current_db" ]    # the dropped database was the one in use (Day 2: String Testing)
        then
            current_db=""              # nothing is selected now
        fi
        ;;
    "USE "*|"use "*)                   # USE followed by anything (Day 3: The case command, patterns)
        db_exists "$2"                 # prints the error itself if it is missing
        if [ $? -eq 0 ]
        then
            current_db=$2              # remember the database for the table statements
            echo "Database changed to $2"
        fi
        ;;
    *)                                 # every other statement works on tables
        if [ -z "$current_db" ]        # no database was chosen yet (Day 2: String Testing -z)
        then
            echo "Unknown statement, or no database selected (type: USE name)"
            return 1
        fi
        cd "databases/$current_db"     # table functions work inside the database directory (Day 1: Directory Hierarchy)
        case "$1 $2" in                # look at the first two words again (Day 3: The case command)
        "SHOW TABLES"|"show tables")
            list_tables
            ;;
        "DROP TABLE"|"drop table")
            drop_table "$3"
            ;;
        "CREATE TABLE"|"create table") # words now: CREATE TABLE students id int primary key name string
            table=$3
            pk=""                      # primary key column, empty until PRIMARY KEY is seen
            cols=()                    # empty array that will hold name type name type ... (Day 3: Arrays)
            shift 3                    # drop CREATE TABLE students; $1 is now the first column name (Day 3: The shift command)
            while [ $# -gt 0 ]         # repeat while there are words left (Day 3: The while command, The shift command example)
            do
                col=$1                 # the column name
                cols[${#cols[@]}]=$1   # add the name at the end of the array (Day 3: Arrays - Examples)
                shift                  # next word (Day 3: The shift command)
                cols[${#cols[@]}]=$1   # add the type
                shift
                if [ "$1 $2" = "PRIMARY KEY" -o "$1 $2" = "primary key" ]   # the next two words mark this column; -o is or (Day 2: Testing and logical operations)
                then
                    pk=$col            # this column is the primary key
                    shift 2            # drop the two words PRIMARY KEY
                fi
            done
            if [ -z "$pk" ]            # no column was marked
            then
                echo "One column must be marked PRIMARY KEY"
            else
                create_table "$table" "$pk" "${cols[@]}"   # same function as the table menu; ${cols[@]} gives all elements (Day 3: Arrays)
            fi
            ;;
        "INSERT INTO"|"insert into")   # words now: INSERT INTO students VALUES 1 Ahmed
            table=$3
            if [ "$4" != VALUES -a "$4" != values ]   # the fourth word must be VALUES
            then
                echo "Syntax error: expected INSERT INTO table VALUES (v1, v2, ...)"
            else
                cols=()                # empty array that will hold the values (Day 3: Arrays)
                shift 4                # drop INSERT INTO students VALUES; only the values are left (Day 3: The shift command)
                while [ $# -gt 0 ]     # one loop turn per value
                do
                    cols[${#cols[@]}]=$1   # add the value at the end of the array
                    shift
                done
                insert_row "$table" "${cols[@]}"   # same function as the table menu
            fi
            ;;
        "SELECT all"|"select all")     # words now: SELECT all FROM students  or  ... WHERE id 1
            if [ "$3" != FROM -a "$3" != from ]   # the third word must be FROM
            then
                echo "Syntax error: expected SELECT * FROM table"
            else
                if [ $# -eq 4 ]        # exactly 4 words: there is no WHERE part (Day 2: Integer Testing)
                then
                    select_rows "$4"   # all rows
                else
                    check_where "$4" "$5" "$6"   # WHERE must use the primary key
                    if [ $? -eq 0 ]
                    then
                        select_rows "$4" "$7"   # one row; $7 is the value
                    fi
                fi
            fi
            ;;
        "DELETE FROM"|"delete from")   # words now: DELETE FROM students WHERE id 1
            check_where "$3" "$4" "$5"
            if [ $? -eq 0 ]
            then
                delete_row "$3" "$6"   # $6 is the primary key value
            fi
            ;;
        "UPDATE "*|"update "*)         # words now: UPDATE students SET name Ali WHERE id 1
            if [ "$3" != SET -a "$3" != set ]   # the third word must be SET
            then
                echo "Syntax error: expected UPDATE table SET column = value WHERE primary_key = value"
            else
                check_where "$2" "$6" "$7"
                if [ $? -eq 0 ]
                then
                    update_row "$2" "$8" "$4" "$5"   # table, primary key value, column, new value
                fi
            fi
            ;;
        *)                             # nothing matched (Day 3: The case command)
            echo "Unknown statement"
            ;;
        esac
        cd ../..                       # go back to the script folder (Day 1: Directory Hierarchy)
        ;;
    esac
}

# the screen shown after choosing SQL Mode in the main menu
function sql_mode {
    typeset line
    echo "Type SQL statements. Type exit to go back to the menu."
    while true                         # loop until exit (Day 3: The while command, The break command)
    do
        echo "sql>"                    # the prompt
        read line                      # the whole line goes in one variable (Day 2: Reading User Input)
        if [ $? -ne 0 ]                # read fails when the input is closed (Control-d)
        then
            break
        fi
        case $line in                  # (Day 3: The case command)
        exit|EXIT|"exit;"|"EXIT;")
            break                      # leave SQL mode (Day 3: The break command)
            ;;
        *)
            run_sql "$line"            # run the statement
            ;;
        esac
    done
}
