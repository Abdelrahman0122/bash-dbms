# Database functions. A database is a directory inside databases/
# Every function takes the database name as $1
# Day 1 / Day 2 / Day 3 in the comments = the lecture, then the slide title.

# prints an error and returns 1 if the database is not there
function db_exists {                   # define a function (Day 3: Functions - Format)
    valid_name "$1"                    # check the name first; $1 is the first argument (Day 2: Predefined Variables)
    if [ $? -eq 0 ]                    # return code 0 means the name is valid (Day 2: Predefined Variables $?, Integer Testing)
    then
        if ls "databases/$1" > /dev/null 2>&1   # if uses the exit status of ls; output and errors are hidden (Day 2: The if command, Day 1: Redirection)
        then
            return 0                   # the directory is there (Day 3: Functions - return)
        fi
    fi
    echo "Database $1 does not exist"  # error message with the name inside double quotes (Day 2: quoting)
    return 1                           # tell the caller it failed
}

function create_db {                   # Main menu item: Create Database
    valid_name "$1"                    # check the name
    if [ $? -ne 0 ]                    # not 0 means the name is bad (Day 2: Integer Testing)
    then
        echo "Invalid name: start with a letter or _ and use only letters, digits and _"
        return 1                       # stop the function here (Day 3: Functions - return)
    fi
    if ls "databases/$1" > /dev/null 2>&1   # ls succeeds only if the directory already exists (Day 2: The if command)
    then
        echo "Database $1 already exists"
        return 1                       # do not create it twice
    fi
    mkdir "databases/$1"               # the database is a new directory (project hint)
    echo "Database $1 created"
}

function list_dbs {                    # Main menu item: List Databases
    if [ -z "$(ls databases)" ]        # $( ) puts the output of ls in the test; -z is true when it is empty (Day 3: Substitutions, Day 2: String Testing)
    then
        echo "No databases yet"
    else
        ls databases                   # each directory name is a database
    fi
}

function connect_db {                  # Main menu item: Connect To Database
    db_exists "$1"                     # prints the error itself if it is missing
    if [ $? -ne 0 ]                    # the database is not there (Day 2: Predefined Variables $?)
    then
        return 1
    fi
    cd "databases/$1"                  # move inside the database directory (Day 1: Directory Hierarchy)
    echo "Connected to $1"
    table_menu "$1"                    # show the second menu, defined in table.sh (Day 3: Functions)
    cd ../..                           # go back up two levels to the script folder (Day 1: Directory Hierarchy)
}

function drop_db {                     # Main menu item: Drop Database
    db_exists "$1"                     # prints the error itself if it is missing
    if [ $? -ne 0 ]                    # the database is not there
    then
        return 1
    fi
    rm -r "databases/$1"               # remove the directory and every table inside it
    echo "Database $1 dropped"
}
