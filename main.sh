#!/usr/bin/bash
# Bash DBMS - main menu and shared checks
# Run it from its own folder:  ./main.sh
#
# The comment beside each line says what the line does and where it is in the lectures.
# Day 1 = Shell Script-Day One, Day 2 = Day Two, Day 3 = Day Three, then the slide title.
# The first line above is the shell path line (Day 2: Creating a shell Script).

ls databases > /dev/null 2>&1          # try to list the folder, hide output and errors (Day 1: Redirecting Standard Output / Error)
if [ $? -ne 0 ]                        # $? is the return code of ls; not 0 means the folder is missing (Day 2: Predefined Variables, Integer Testing)
then
    mkdir databases                    # create the folder that holds all databases (project hint: database = directory)
fi

# a name starts with a letter or underscore, then letters, digits, underscores
function valid_name {                  # define a function (Day 3: Functions - Format)
    if [[ $1 = [a-zA-Z_]*([a-zA-Z0-9_]) ]]   # $1 is the first argument; [[ ]] matches it against a pattern (Day 3: The break command "new test command", ksh Sub Patterns)
    then
        return 0                       # 0 means the name is good (Day 3: Functions - Example, return)
    fi
    return 1                           # anything else means the name is bad
}

function valid_int {                   # checks that a value is a whole number (Day 3: Functions)
    if [[ $1 = ?(-)+([0-9]) ]]         # optional minus ?(-) then one or more digits +([0-9]) (Day 3: ksh Sub Patterns)
    then
        return 0                       # it is an integer
    fi
    return 1                           # it is not an integer
}

# $1 = type (int or string), $2 = value
# a string is letters, digits and _ . @ -   (no spaces, no colon, not starting with -)
function valid_value {                 # checks a value against its column type (Day 3: Functions)
    if [ "$1" = int ]                  # string test: is the type int? (Day 2: Testing - String Testing)
    then
        valid_int "$2"                 # call the other function with the value (Day 3: Functions)
        return $?                      # give back the same result valid_int gave (Day 2: Predefined Variables $?)
    fi
    if [[ $2 = [a-zA-Z0-9_.@]*([a-zA-Z0-9_.@-]) ]]   # a string: only safe characters, zero or more after the first (Day 3: ksh Sub Patterns)
    then
        return 0                       # the string is good
    fi
    return 1                           # the string has a space or a special character
}

source ./db.sh                         # load the database functions into this shell (Day 2: Example - Using sourcing)
source ./table.sh                      # load the table functions into this shell (Day 2: Using sourcing)
source ./sql.sh                        # load the SQL mode, the project bonus (Day 2: Using sourcing)

# the select loop is left with break after every choice,
# so the while loop starts it again and the menu is shown again
while true                             # loop forever until a break (Day 3: The while command, The break command)
do
    PS3="Main menu > "                 # PS3 is the prompt that select shows (Day 3: The select command and Menus)
    select choice in "Create Database" "List Databases" "Connect To Database" "Drop Database" "SQL Mode" "Exit"   # print a numbered menu, the picked item goes in choice (Day 3: select)
    do
        case $choice in                # decide what to do with the picked item (Day 3: The case command)
        "Create Database")             # the user picked 1
            echo "Database name:"      # ask the question
            read name                  # put the answer in the variable name (Day 2: Reading User Input)
            create_db "$name"          # call the function from db.sh; quotes keep the answer as one word (Day 2: quoting)
            ;;                         # end of this case branch (Day 3: The case command)
        "List Databases")              # the user picked 2
            list_dbs                   # call the function from db.sh
            ;;
        "Connect To Database")         # the user picked 3
            echo "Database name:"
            read name                  # read the database name (Day 2: Reading User Input)
            connect_db "$name"         # opens the table menu for that database
            ;;
        "Drop Database")               # the user picked 4
            echo "Database name:"
            read name                  # read the database name (Day 2: Reading User Input)
            drop_db "$name"            # call the function from db.sh
            ;;
        "SQL Mode")                    # the user picked 5
            sql_mode                   # call the function from sql.sh; type SQL instead of using the menus
            ;;
        "Exit")                        # the user picked 6
            break 2                    # leave 2 loops: select and while, so the script ends (Day 3: Example for Nested Loops)
            ;;
        *)                             # anything that is not in the menu (Day 3: The case command)
            echo "$REPLY is not one of the choices, try again"   # REPLY holds what the user typed (Day 3: select and Menus)
            ;;
        esac
        break                          # leave select so while shows the menu again (Day 3: The break command)
    done
    # select fails only when the input is closed (Control-d)
    if [ $? -ne 0 ]                    # return code of select is not 0 (Day 2: Predefined Variables, Integer Testing)
    then
        break                          # stop the while loop and end the script (Day 3: The break command)
    fi
done
