#!/bin/bash

#######################################################################
# Copyright 2015--2016 Internet2
#
# Licensed under the Apache License, Version 2.0 (the "License");
# you may not use this file except in compliance with the License.
# You may obtain a copy of the License at
#
#     http://www.apache.org/licenses/LICENSE-2.0
#
# Unless required by applicable law or agreed to in writing, software
# distributed under the License is distributed on an "AS IS" BASIS,
# WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
# See the License for the specific language governing permissions and
# limitations under the License.
#######################################################################

#######################################################################
# help message
#######################################################################

display_help () {
/bin/cat <<- HELP_MSG
	NOTE: Run check_idp_error_urls.sh before running this script!
	
	Given the results of a previously executed probe, this script
	converts the flat text files produced by that probe into a set 
	of JSON files suitable for display on a web page. 

	Usage: ${0##*/} [-hvq] -d IO_DIR [-o OUT_DIR] REGISTRAR_ID
	
	The -d option is required. The IO_DIR argument is an input 
	directory that contains the output of the probe_shib_idps.sh 
	script (which happens to have an identical command-line option, 
	btw). The OUT_DIR argument to the -o option is the output 
	directory for the current script. All of the JSON files will 
	be written to this directory. If the -o option is omitted, the 
	JSON files will be written to IO_DIR instead.
HELP_MSG
}

#######################################################################
# Bootstrap
#######################################################################

script_name=${0##*/}  # equivalent to basename $0
script_bin=${0%/*}  # equivalent to dirname $0

# library filenames
COMMAND_PATHS_FILENAME=command_paths.sh
COMPATIBLE_MKTEMP_FILENAME=compatible_mktemp.sh
MD_TOOLS_FILENAME=md_tools.sh

#######################################################################
# Process command-line options and arguments
#######################################################################

help_mode=false; quiet_mode=false; verbose_mode=false
local_opts=
while getopts ":hqvd:o:" opt; do
	case $opt in
		h)
			help_mode=true
			;;
		q)
			quiet_mode=true
			verbose_mode=false
			#local_opts="$local_opts -$opt"
			;;
		v)
			quiet_mode=false
			verbose_mode=true
			local_opts="$local_opts -$opt"
			;;
		d)
			io_dir="$OPTARG"
			;;
		o)
			out_dir="$OPTARG"
			;;
		\?)
			echo "ERROR: $script_name: Unrecognized option: -$OPTARG" >&2
			exit 2
			;;
		:)
			echo "ERROR: $script_name: Option -$OPTARG requires an argument" >&2
			exit 2
			;;
	esac
done

if $help_mode; then
	display_help
	exit 0
fi

# check the IO directory
if [ -z "$io_dir" ]; then
	echo "ERROR: $script_name: IO_DIR (option -d) is missing" >&2
	exit 2
fi
if [ ! -d "$io_dir" ]; then
	echo "ERROR: $script_name: IO_DIR does not exist: $io_dir" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using IO_DIR: %s\n" "$io_dir"

# check the output directory
if [ -z "$out_dir" ]; then
	out_dir="$io_dir"
else
	if [ ! -d "$out_dir" ]; then
		echo "ERROR: $script_name: OUT_DIR does not exist: $out_dir" >&2
		exit 2
	fi
fi
$verbose_mode && printf "$script_name using OUT_DIR: %s\n" "$out_dir"

shift $(( OPTIND - 1 ))
if [ "$#" -ne 1 ]; then
	echo "ERROR: $script_name found $# command-line arguments (1 required)" >&2
	exit 2
fi
registrarID=$1

#######################################################################
# Initialization
#######################################################################

# Load the compatibility script
COMPATIBILITY_SCRIPT="$io_dir/compatibility.sh"
$verbose_mode && printf "$script_name sourcing compatibility script: %s\n" "$COMPATIBILITY_SCRIPT"
source "$COMPATIBILITY_SCRIPT" >&2
exit_status=$?
if [ $exit_status -ne 0 ]; then
	echo "ERROR: $script_name failed to source $COMPATIBILITY_SCRIPT (exit status $exit_status)" >&2
	exit $exit_status
fi

if $quiet_mode; then
	# redirect stdout to the bit bucket (stderr below)
	exec 1>/dev/null

	# redirect stderr to a file
	exec 2>"$ERROR_LOG_FILE"
fi

# determine the source lib directory
if [ -z "$LIB_DIR" ]; then
	echo "ERROR: $script_name requires env var LIB_DIR" >&2
	exit 2
fi
if [ ! -d "$LIB_DIR" ]; then
	echo "ERROR: $script_name: directory does not exist: $LIB_DIR" >&2
	exit 2
fi
$verbose_mode && printf "$script_name using source lib directory: %s\n" "$LIB_DIR"

# source lib files (always source command_paths first)
for source_filename in $COMMAND_PATHS_FILENAME $COMPATIBLE_MKTEMP_FILENAME $MD_TOOLS_FILENAME; do
	source_file="$LIB_DIR/$source_filename"
	if [ ! -f "$source_file" ]; then
		echo "ERROR: $script_name: file does not exist: $source_file" >&2
		exit 2
	fi
	$verbose_mode && printf "$script_name sourcing lib file: %s\n" "$source_file"
	source "$source_file" >&2
	exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: $script_name failed to source script $source_file" >&2
		exit $exit_status
	fi
done

# create a temporary directory
#tmp_dir=$( make_temp_file -d )
#if [ ! -d "$tmp_dir" ] ; then
#	printf "ERROR: $script_name unable to create temporary dir\n" >&2
#	exit 2
#fi
#$verbose_mode && printf "$script_name creating temp dir: %s\n" "$tmp_dir"

#######################################################################
# Functions
#######################################################################

escape_special_json_chars () {
	local str="$1"
	echo "$str" | $_SED -e 's/"/\\"/g'
}

append_json_total_object () {
	/bin/cat <<- JSON_TOTAL_OBJECT
	  {
	    "heading": "$heading",
	    "value": $( printf "%d" $value )
	  }
JSON_TOTAL_OBJECT
}

print_idp_summary () {
	# begin array
	printf "[\n"

	heading="Number of IdPs with a good errorURL"
	value=0
	if [ -f "$IDP_ERROR_URL_LOG_FILE" ]; then
		value=$( /bin/cat $IDP_ERROR_URL_LOG_FILE \
			| $_GREP " $registrarID\$" \
			| $_GREP "^0 redirects:.;response:200" \
			| /usr/bin/wc -l
		)
	fi
	append_json_total_object
	
	printf "  ,\n"

	heading="Number of IdPs with a bad errorURL"
	value=0
	if [ -f "$IDP_ERROR_URL_LOG_FILE" ]; then
		value=$( /bin/cat $IDP_ERROR_URL_LOG_FILE \
			| $_GREP " $registrarID\$" \
			| $_GREP -v "^0 redirects:.;response:200" \
			| /usr/bin/wc -l
		)
	fi
	append_json_total_object
	
	printf "  ,\n"

	heading="Number of IdPs with NO errorURL"
	value=0
	if [ -f "$NO_ERROR_URL_FILE" ]; then
		value=$( /bin/cat $NO_ERROR_URL_FILE \
			| $_GREP " $registrarID\$" \
			| /usr/bin/wc -l
		)
	fi
	append_json_total_object

	# end array
	printf "]\n"
}

append_json_object () {
	local orgName=$( escape_special_json_chars "$orgName" )
	local displayName=$( escape_special_json_chars "$displayName" )
	local entityID=$( escape_special_json_chars "$entityID" )
	local errorURL=$( escape_special_json_chars "$errorURL" )
	local curlExitCode=$( escape_special_json_chars "$curlExitCode" )
	local httpResponseCode=$( escape_special_json_chars "$httpResponseCode" )

	/bin/cat <<- JSON_OBJECT
	  {
	    "OrganizationName": "$orgName",
	    "DisplayName": "$displayName",
	    "entityID": "$entityID",
	    "errorURL": "$errorURL",
	    "curlExitCode": "$curlExitCode",
	    "HTTPResponseCode": "$httpResponseCode"
	  }
JSON_OBJECT
}

print_idp_list () {
	isFirstObject=true

 	# begin output list
	printf "[\n"
	
	# print list of IdPs with an errorURL in metadata
	entityIDs=$( /bin/cat "$IDP_ERROR_URL_LOG_FILE" \
		| $_GREP " $registrarID\$" \
		| $_CUT -f4 -d" "
	)
	if [ -n "$entityIDs" ]; then
		for entityID in $entityIDs; do
			# print leading comma unless this is the first object in the array
			if $isFirstObject; then
				isFirstObject=false
			else
				printf "  ,\n"
			fi
		
			# get the names for this IdP
			names=$( /bin/cat "$IDP_NAMES_FILE" | $_GREP -m 1 "^$entityID\t" )
			displayName=$( echo "$names" | $_CUT -f2 )
			orgName=$( echo "$names" | $_CUT -f3 )
			
			# get the errorURL for this IdP
			log=$( /bin/cat "$IDP_ERROR_URL_LOG_FILE" | $_GREP -F -m 1 " $entityID " )
			errorURL=$( echo "$log" | $_CUT -f3 -d" " )
		
			# get the codes for this IdP
			curlExitCode=$( echo "$log" | $_CUT -f1 -d" " )
			httpResponseCode=$( echo "$log" | $_SED -e 's/^.*response:\([^;]*\).*$/\1/' )
		
			append_json_object
		done
	fi
	
	# print list of IdPs with no errorURL in metadata
	entityIDs=$( /bin/cat "$NO_ERROR_URL_FILE" \
		| $_GREP " $registrarID\$" \
		| $_CUT -f1 -d" "
	)
	if [ -n "$entityIDs" ]; then
		for entityID in $entityIDs; do
			# print leading comma unless this is the first object in the array
			if $isFirstObject; then
				isFirstObject=false
			else
				printf "  ,\n"
			fi
		
			# get the names for this IdP
			names=$( /bin/cat "$IDP_NAMES_FILE" | $_GREP -m 1 "^$entityID\t" )
			displayName=$( echo "$names" | $_CUT -f2 )
			orgName=$( echo "$names" | $_CUT -f3 )
		
			# the rest are no-ops
			errorURL=NONE
			curlExitCode=NA
			httpResponseCode=NA
		
			append_json_object
		done
	fi

	# end output list
	printf "]\n"
}

#######################################################################
# Main processing
#######################################################################

# output files
idp_summary_file="$out_dir/local-idp-error-url-summary.json"
idp_list_file="$out_dir/local-idp-error-url-list.json"

# clean up
/bin/rm -f "$idp_summary_file"
/bin/rm -f "$idp_list_file"

# print summary of IdPs
$verbose_mode && printf "$script_name printing file: %s\n" "$idp_summary_file"
print_idp_summary > "$idp_summary_file"

# print list of IdP errorURLs
$verbose_mode && printf "$script_name printing file: %s\n" "$idp_list_file"
print_idp_list > "$idp_list_file"

exit 0
