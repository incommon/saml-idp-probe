#!/bin/bash

#######################################################################
# Copyright 2015--2017 Internet2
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

script_version="0.5"
user_agent_string="Check IdP Error URLs ${script_version}"

#######################################################################
# help message
#######################################################################

display_help () {
/bin/cat <<- HELP_MSG
	${user_agent_string}

	Given a list of entityIDs and a metadata source, for each IdP
	probe its errorURL in metadata (if any).

	Usage: ${0##*/} [-hvq] [-d OUT_DIR] [-t CONNECT_TIME [-m MAX_TIME]] (-u MDQ_BASE_URL | -f MD_PATH) [ID ...]
	
	The script optionally takes a sequence of identifiers on the command
	line. If none are given, the script takes its input from stdin.
	
	Options:
	   -h      Display this message
	   -v      Write verbose messages to stdout
	   -q      Run quietly (i.e., write no messages to the terminal)
	   -d      Path to an output directory
	   -t      Time (in secs) allotted to connect to the host
	   -m      Maximum time (in secs) allotted to complete a probe
	   -u      Base URL of a Metadata Query Server
	   -f      Path to a local metadata file

	Option -h is mutually exclusive of all other options. Options
	-q and -v are mutually exclusive of each other. Likewise options -u 
	and -f are mutually exclusive of each other. If option -q is used, 
	option -d is recommended as well, otherwise the script will produce
	no output whatsoever.
	
	Option -v is a useful debugging tool. OTOH, option -q suppresses 
	all output to the terminal, even error messages. Options -q and -d
	are often used together for cron jobs.
	
	The argument of the -t option is the TCP connect time, that is, 
	the maximum time (in secs) allotted to make a TCP connection. 
	Note that the TCP connect time includes the time it takes to 
	do a DNS name lookup. Since the latter is unconstrained, it may
	consume all available TCP connect time. Thus the TCP connect 
	time should be kept small (say, less than 10 seconds) since 
	larger values will slow this script considerably. The default
	value of this option is $connect_timeout_default secs.

	The argument of the -m option is the maximum total time (in secs)
	allotted to each probe. A reasonable value is a few seconds
	beyond the TCP connect time. Any value less than the TCP connect
	time prevents the script from initializing. If the -m option is
	present on the command line, then the -t option must also be 
	present. If the -m option is omitted, its value is set to the 
	TCP connect time plus 2 secs, whether or not the -t option is
	present.
	
	Entity metadata is required to process each identifier. Metadata is 
	obtained in one of two ways, by consulting a Metadata Query Server 
	just-in-time or by using a suitably configured metadata aggregate
	(perhaps the same aggregate from which the entityIDs were taken). 
	These correspond to options -u and -f, respectively. Exactly one of 
	these options is required.
	
	Option -f takes an optional file argument (MD_PATH), the absolute 
	path to a local SAML metadata file. The script searches this file for 
	a corresponding entity descriptor as it processes each identifier.
	
	Option -u takes an optional URI argument (MDQ_BASE_URL), the base 
	URL of a Metadata Query Server (i.e., a server that conforms to the 
	Metadata Query Protocol). The base URL is used to construct an MDQ 
	request URL, which the script uses to request entity metadata 
	just-in-time.
	
	LIBRARY
	
	Environment variable LIB_DIR specifies a directory containing at
	least the following library files, which act as helper scripts for 
	${0##*/}:

	$LIB_FILENAMES
	
	STANDARD OUTPUT
	
	By default, the script outputs an abbreviated log to stdout (but 
	this may be suppressed by use of the -q option). A line of 
	standard output has the following space-delimited fields:

	  1) code: a curl exit code
	  2) output: a curl output string
	  3) errorURL: the actual errorURL in metadata

	  See the curl man page (http://linux.die.net/man/1/curl) for a
	  brief description of possible exit codes. 
	  
	  The output string has the following format:

	  redirects:9;response:999;dns:9.999;tcp:9.999;ssl:9.999;total:9.999

	  The redirects in the output string are the number of HTTP redirects 
	  followed by this script. The response is the ultimate HTTP response 
	  code. If the probe does not complete, the HTTP response will be 000
	  by convention. The remaining four values in the output string are 
	  times (in secs) computed by curl:

	  dns is the elapsed time up to and including the DNS lookup
	    (curl time_namelookup variable)
	  tcp is the elapsed time up to and including the TCP connection
	    (curl time_connect variable)
	  ssl is the elapsed time up to and including the SSL exchange
	    (curl time_appconnect variable) (only curl 7.19.0 and later)
	  total is the total elapsed time of the probe
	    (curl time_total variable)

	  See the curl man page (curl --write-out option) for detailed 
	  explanations of these timings.
	  
	  By definition, a probe succeeds if its exit code is 0. For our 
	  purposes, a probe completely fails if its exit code is either 6 
	  or 7. (Exit code 6 indicates a DNS lookup failure while code 7 
	  means the host is unreachable on the network.) A probe that times
	  out (exit code 28) is labeled as nonresponsive. All other exit codes 
	  are regarded as indeterminate.
	  
	  The errorURL is the actual URL probed by this script.
	  
	OUTPUT FILES
	
	The script writes a number of output files if (and only if) the 
	-d option is specified on the command line. The output files are 
	written to the given OUT_DIR.

	${NO_ERROR_URL_FILENAME}
	
	  A list of those IdPs in the input that do not expose an 
	  errorURL in metadata.
	  
	  A line in the output file has the following space-delimited fields:

	  1) entityID: the entityID
	  2) registrarID: the registrar ID

	  The entityID is the name of the entity. An entityID is an arbitrary 
	  URI, as given by the entityID XML attribute on the <md:EntityDescriptor> 
	  element in SAML metadata.

	  The registrarID is the name of the registrar that registered the IdP
	  metadata in the first place. By convention, a registrar ID is an
	  arbitrary URI, as given by the registrationAuthority XML attribute
	  on the <mdrpi:RegistrationInfo> extension element in SAML metadata. 
	  Since the latter element is optional in metadata, this field may be 
	  blank in the log file (which is why it is always the last field on 
	  any given output line).

	${IDP_ERROR_URL_LOG_FILENAME}
	
	  A log of each probe. Each line records the result of the probe of 
	  a single entity. A line in the log file has the following 
	  space-delimited fields:

	  1) code: a curl exit code
	  2) output: a curl output string
	  3) errorURL: the errorURL in metadata
	  4) entityID: the entityID
	  5) registrarID: the registrar ID

	  The code, output, and errorURL fields are the same as those 
	  printed to stdout.
	  
	  The entityID and registrarID fields are the same as in the 
	  previous output file. An entity that ends up in this output file 
	  was determined by the script to have an errorURL in metadata.

	${IDP_NAMES_FILENAME}
	
	  The names associated with every entity referenced on the command 
	  line. A line in the log file has the following tab-delimited fields:

	  1) entityID: the entityID
	  2) displayName: the display name of the entity
	  3) organizationName: the name of the organization that owns the entity
	  4) registrarID: the registrar ID

	  The displayName and the organizationName are the mdui:DisplayName
	  and md:OrganizationName in metadata. The english language version
	  (xml:lang="en") is used in each case. If there is no such element
	  in metadata, the field is left blank.

	${ERROR_LOG_FILENAME}

	  If both options -q and -d are given on the command, error and
	  warning messages are recorded in this file.
	
	Examples: ${0##*/} -h
	          ${0##*/} -t ${connect_timeout_default} -m ${max_time_default} \$id
	          cat \$id_file | ${0##*/} -v -t 4 -m 6
	          ${0##*/} -q -f /path/to/md_file.xml \$id1 \$id2 \$id3

	Note that the second example above is the same as no options at all.
HELP_MSG
}

#######################################################################
# Bootstrap
# (anything in this section may be referenced in the help file)
#######################################################################

script_bin=${0%/*}  # equivalent to dirname $0
script_name=${0##*/}  # equivalent to basename $0

# determine the source lib directory
if [ -z "$LIB_DIR" ]; then
	echo "ERROR: $script_name requires env var LIB_DIR" >&2
	exit 2
fi
if [ ! -d "$LIB_DIR" ]; then
	echo "ERROR: $script_name: LIB_DIR does not exist: $LIB_DIR" >&2
	exit 2
fi

# library filenames (always list command_paths first)
LIB_FILENAMES="command_paths.sh
compatible_mktemp.sh
http_tools.sh
md_tools.sh"

# source lib files
for lib_filename in $LIB_FILENAMES; do
	lib_file="$LIB_DIR/$lib_filename"
	if [ ! -f "$lib_file" ]; then
		echo "ERROR: $script_name: lib file does not exist: $lib_file" >&2
		exit 2
	fi
	source "$lib_file"
	status_code=$?
	if [ $status_code -ne 0 ]; then
		echo "ERROR: $script_name failed to source lib file ($status_code) $lib_file" >&2
		exit 2
	fi
done

# default parameter
connect_timeout_default=2

# output filenames
NO_ERROR_URL_FILENAME="idps-no-error-url.txt"
IDP_ERROR_URL_LOG_FILENAME="idp-error-url-log.txt"
IDP_NAMES_FILENAME="idp-names.txt"
ERROR_LOG_FILENAME="error-log.txt"
COMPATIBILITY_SCRIPT_FILENAME="compatibility.sh"

#######################################################################
# Process command-line options and arguments
#######################################################################

help_mode=false; quiet_mode=false; verbose_mode=false
md_query_mode=false; md_file_mode=false
local_opts=; connect_timeout=; max_time=
while getopts ":hqvt:m:u:f:d:" opt; do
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
		t)
			connect_timeout="$OPTARG"
			;;
		m)
			max_time="$OPTARG"
			;;
		u)
			md_query_mode=true
			md_file_mode=false
			mdq_base_url="$OPTARG"
			;;
		f)
			md_query_mode=false
			md_file_mode=true
			md_path="$OPTARG"
			;;
		d)
			OUT_DIR="$OPTARG"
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

# report bootstrap operations
if $verbose_mode; then
	printf "$script_name using source lib directory: %s\n" "$LIB_DIR"
	for lib_filename in $LIB_FILENAMES; do
		lib_file="$LIB_DIR/$lib_filename"
		printf "$script_name sourcing lib file: %s\n" "$lib_file"
	done
fi

# determine the metadata source
if $md_query_mode; then
	if [ -z "$mdq_base_url" ]; then
		echo "ERROR: $script_name: option -u requires an argument" >&2
		exit 2
	fi
	$verbose_mode && printf "$script_name using base URL: %s\n" "$mdq_base_url"
elif $md_file_mode; then
	if [ -z "$md_path" ]; then
		echo "ERROR: $script_name: option -f requires an argument" >&2
		exit 2
	fi
	if [ ! -f "$md_path" ]; then
		echo "ERROR: $script_name: file does not exist: $md_path" >&2
		exit 2
	fi
	$verbose_mode && printf "$script_name using metadata file: %s\n" "$md_path"
else
	echo "ERROR: $script_name: one of options -u or -f required" >&2
	exit 2
fi

# redirect stdout to the bit bucket (stderr below)
$quiet_mode && exec 1>/dev/null

# determine the output directory
if [ -z "$OUT_DIR" ]; then
	DO_NOT_PRINT_FILES=true
	$verbose_mode && printf "$script_name not printing output files\n"
	# redirect stderr to the bit bucket
	$quiet_mode && exec 2>/dev/null
else
	DO_NOT_PRINT_FILES=false
	# create the dir if necessary
	if [ -d "$OUT_DIR" ]; then
		$verbose_mode && printf "$script_name using output dir: %s\n" "$OUT_DIR"
	else
		$verbose_mode && printf "$script_name creating output dir: %s\n" "$OUT_DIR"
		/bin/mkdir "$OUT_DIR"
		exit_status=$?
		if [ $exit_status -ne 0 ]; then
			echo "ERROR: $script_name failed to create out dir ($exit_status) $OUT_DIR" >&2
			exit 2
		fi
	fi
fi

# check consistency of timeout options
if [ -n "$max_time" -a -z "$connect_timeout" ]; then
	echo "ERROR: $script_name: the -m option requires the presence of the -t option" >&2
	exit 2
fi

# set default connect timeout if necessary
if [ -z "$connect_timeout" ]; then
	connect_timeout=$connect_timeout_default
else
	if [ "$connect_timeout" -le 0 ] ; then
		echo "ERROR: $script_name: connect timeout ($connect_timeout) must be a positive integer" >&2
		exit 2
	fi
fi

# compute max time if necessary
if [ -z "$max_time" ]; then
	max_time=$(( connect_timeout + 2 ))
else
	if [ "$max_time" -le "$connect_timeout" ]; then
		echo "ERROR: $script_name: max time ($max_time) must be greater than the connect timeout ($connect_timeout)" >&2
		exit 2
	fi
fi

if $verbose_mode; then
	printf "$script_name using connect timeout: %d secs\n" $connect_timeout
	printf "$script_name using max time: %d secs\n" $max_time
fi

#####################################################################
# Initialization
#####################################################################

# determine temporary directory
if [ -n "$TMPDIR" ] && [ -d "$TMPDIR" ]; then
	# use system temporary directory (remove trailing slash)
	TMP_DIR="${TMPDIR%%/}/saml-idp-probe"
	$verbose_mode && printf "$script_name using temp dir: %s\n" "$TMP_DIR"
else
	# create temporary directory
	tmp_dir="$( make_temp_file -d )"
	if [ ! -d "$tmp_dir" ] ; then
		printf "ERROR: $script_name unable to create temporary dir\n" >&2
		exit 2
	fi
	# use temporary directory (remove trailing slash)
	TMP_DIR="${tmp_dir%%/}/saml-idp-probe"
	$verbose_mode && printf "$script_name creating temp dir: %s\n" "$TMP_DIR"
fi
if [ ! -d "$TMP_DIR" ]; then
	/bin/mkdir "$TMP_DIR"
	exit_status=$?
	if [ $exit_status -ne 0 ]; then
		echo "ERROR: $script_name failed to create tmp dir ($exit_status) $TMP_DIR" >&2
		exit 2
	fi
fi

# temp file  TODO: store each response separately?
HTTP_RESPONSE_FILE="${TMP_DIR}/http_response.txt"

# read the input into a temporary file
IN_FILE="${TMP_DIR}/tmp_entityids_in_$$.txt"
shift $(( OPTIND - 1 ))
if [ "$#" -gt 0 ]; then
	# read input from the command line
	while (( "$#" )); do
		# copy command-line arg into the temp file
		echo "$1" >> "$IN_FILE"
		shift
	done
else
	# read input from stdin
	/bin/cat - > "$IN_FILE"
fi
$verbose_mode && printf "$script_name processing temp input file: %s\n" "$IN_FILE"

#####################################################################
# Output functions
#####################################################################

init_out_files () {
	$DO_NOT_PRINT_FILES && return
	
	# output files
	NO_ERROR_URL_FILE="$OUT_DIR/$NO_ERROR_URL_FILENAME"
	IDP_ERROR_URL_LOG_FILE="$OUT_DIR/$IDP_ERROR_URL_LOG_FILENAME"
	IDP_NAMES_FILE="$OUT_DIR/$IDP_NAMES_FILENAME"
	ERROR_LOG_FILE="$OUT_DIR/$ERROR_LOG_FILENAME"
	COMPATIBILITY_SCRIPT_FILE="$OUT_DIR/$COMPATIBILITY_SCRIPT_FILENAME"
	
	# clean up from last time if necessary
	/bin/rm -f "$NO_ERROR_URL_FILE"
	/bin/rm -f "$IDP_ERROR_URL_LOG_FILE"
	/bin/rm -f "$IDP_NAMES_FILE"
	/bin/rm -f "$ERROR_LOG_FILE"

	# redirect stderr to a file
	if $quiet_mode; then
		$_TOUCH "$ERROR_LOG_FILE"
		exec 2>"$ERROR_LOG_FILE"
	fi

	# output cross-script compatibility info
	$verbose_mode && printf "$script_name writing compatibility file: %s\n" "$COMPATIBILITY_SCRIPT_FILE"
	/bin/cat <<- COMPATIBILITY_SCRIPT > $COMPATIBILITY_SCRIPT_FILE
	# exactly one of the following two global vars will be nonempty
	MD_PATH=$md_path
	MDQ_BASE_URL=$mdq_base_url
	# output files
	NO_ERROR_URL_FILE=$NO_ERROR_URL_FILE
	IDP_ERROR_URL_LOG_FILE=$IDP_ERROR_URL_LOG_FILE
	IDP_NAMES_FILE=$IDP_NAMES_FILE
	ERROR_LOG_FILE=$ERROR_LOG_FILE
	# temporary output directory
	TMP_DIR="$TMP_DIR"
COMPATIBILITY_SCRIPT
}

print_idp_names_logfile () {
	$DO_NOT_PRINT_FILES && return

	local names=$1

	printf "%s\n" "$names" >> "$IDP_NAMES_FILE"
}

print_no_error_url_logfile () {
	$DO_NOT_PRINT_FILES && return

	local entityID=$1
	local registrarID=$2
	
	printf "%s %s\n" "$entityID" "$registrarID" >> "$NO_ERROR_URL_FILE"
}

print_idp_error_url_logfile () {
	$DO_NOT_PRINT_FILES && return

	local logfile=$1

	printf "%s %s %s " "$status_code" "$output" "$errorURL" >> "$IDP_ERROR_URL_LOG_FILE"
	printf "%s %s\n" "$entityID" "$registrarID" >> "$IDP_ERROR_URL_LOG_FILE"
}

#####################################################################
# Helper functions
#####################################################################

# depends on:
#   md_tools.sh
#   http_tools.sh
#   extract_entity.xsl
#
get_entity_descriptor () {

	local status_code

	# get entity metadata for this entityID
	if $md_file_mode; then
		entityDescriptor=$( getEntityFromFile -f "$md_path" $entityID )
	else
		entityDescriptor=$( getEntityFromServer -T "$tmp_dir" -u "$mdq_base_url" $entityID )
	fi
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain metadata for entity: $entityID" >&2
		[ "$status_code" -gt 1 ] && return 3
		return 1
	fi
	
	return 0
}

# depends on:
#   md_tools.sh
#   entity_endpoints_txt.xsl
#   entity_idp_names_txt.xsl
#
parse_entity_descriptor () {

	local status_code
	local names
	
	# short-circuit if this entity is not an IdP
	if ! echo "$entityDescriptor" | $_GREP -Eq '<(md:)?IDPSSODescriptor '; then
		echo "WARNING: $FUNCNAME: entity is not an IdP: $entityID" >&2
		return 1
	fi
	
	# list all the IdP SSO endpoints in the entity descriptor
	endpoints=$( echo "$entityDescriptor" \
		| listEndpoints \
		| filterEndpoints -r IDPSSODescriptor -t SingleSignOnService
	)
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain IdP SSO endpoints for entity: $entityID" >&2
		return 3
	fi

	# every IdP MUST have at least one SSO endpoint
	if [ -z "$endpoints" ]; then
		echo "ERROR: $FUNCNAME: entity has no IdP SSO endpoints: $entityID" >&2
		return 4
	fi

	# extract the IdP names (for logging purposes)
	names=$( echo "$entityDescriptor" | extractIdPNames )
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		echo "ERROR: $FUNCNAME: unable to obtain IdP names for entity: $entityID" >&2
		return 5
	fi
	
	# to be removed (but this will require major refactoring)
	print_idp_names_logfile "$names"
	
	# IdP mdui:DisplayName
	displayName=$( echo "$names" | $_CUT -f2 )
	[ -z "$displayName" ] && displayName=NULL
	
	# md:OrganizationName is best for metadata registered by InCommon
	# (admittedly, should be using md:OrganizationDisplayName instead)
	orgName=$( echo "$names" | $_CUT -f3 )
	[ -z "$orgName" ] && orgName=NULL
	
	# mdrpi:RegistrationInfo/@registrationAuthority
	registrarID=$( echo "$names" | $_CUT -f5 )
	[ -z "$registrarID" ] && registrarID=NULL
	
	return 0
}

#####################################################################
# Main processing
#####################################################################

init_out_files

if $verbose_mode; then
	num_entityIDs=$( /bin/cat $IN_FILE | /usr/bin/wc -l )
	printf "$script_name processing %d entityIDs\n" $num_entityIDs
fi

# compute curl command-line options
curl_opts="--connect-timeout ${connect_timeout} --max-time ${max_time}"
curl_opts="${curl_opts} --insecure --tlsv1"
curl_opts="${curl_opts} --location --max-redirs 7"
$verbose_mode && printf "$script_name using curl opts: %s\n" "$curl_opts"

# iterate over all entityIDs in the file
/bin/cat $IN_FILE | while read entityID; do
	
	# if status_code > 1, a fatal error occurred
	
	# get entity metadata
	get_entity_descriptor
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
	
	# parse entity metadata
	parse_entity_descriptor
	status_code=$?
	if [ "$status_code" -ne 0 ]; then
		[ "$status_code" -gt 1 ] && exit "$status_code"
		continue
	fi
	
	# extract the errorURL from the entity descriptor
	errorURL=$( echo "$entityDescriptor" \
		| $_GREP -E -m 1 '<(md:)?IDPSSODescriptor.* errorURL=' \
		| $_SED -e 's/^.* errorURL="\([^"]*\).*$/\1/'
	)
	
	# if there is no errorURL, short-circuit the while-loop
	if [ -z "$errorURL" ]; then
		print_no_error_url_logfile "$entityID" "$registrarID"
		echo "INFO: $script_name: IdP has no errorURL: $entityID"
		continue
	fi
	
	# request the errorURL
	output=$( /usr/bin/curl --silent $curl_opts \
		--user-agent "${user_agent_string}" \
		--output "$HTTP_RESPONSE_FILE" \
		--write-out 'redirects:%{num_redirects};response:%{http_code};dns:%{time_namelookup};tcp:%{time_connect};ssl:%{time_appconnect};total:%{time_total}' \
		"$errorURL"
	)
	status_code=$?
	
	printf "%s %s %s\n" "$status_code" "$output" "$errorURL"
	print_idp_error_url_logfile "$g"
done

exit
