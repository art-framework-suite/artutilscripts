#!/bin/bash
source /cvmfs/larsoft.opensciencegrid.org/products/setup
setup git
export FILTER_BRANCH_SQUELCH_WARNING=1

graftit () {
    export GIT_AUTHOR_NAME='Scisoft Team'
    export GIT_AUTHOR_EMAIL='scisoft-team@listserv.fnal.gov'
    export GIT_AUTHOR_DATE="Thu, 01 Jan 1970 00:00:00 +0000" 
    export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME
    export GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
    export GIT_COMMITTER_DATE=$GIT_AUTHOR_DATE
    export COMMIT_TITLE="Truncating history at commit $1" 
    GRAFTBASE=$(echo $COMMIT_TITLE |  git commit-tree $1^{tree})
    git replace --graft $1 $GRAFTBASE
    git filter-branch -f $GRAFTBASE..HEAD
}

filterit () {
  case $1 in
    nuevdb)
      # redmine parent
      PARENT=24851044c2d07c3bcc005031a084bbddfb21db79
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    nug4)
      # redmine parent
      PARENT=4817f861cc25b8601fc50d0552c033eda397fd21
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    nugen)
      # redmine parent
      PARENT=7e6263200124727c6607cbfb92a1714ea991a1de
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    nurandom)
      # redmine parent
      PARENT=88d25c3ae8bf9750dc4dc6407fdbec6d5dbb57fa
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    nusimdata)
      # redmine parent
      PARENT=e04b6c33e278da85fdc95963ccd86c4969bddbe3
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larana)
      # redmine parent
      PARENT=f14952234f7e42fee338ef003b5ace8c9b93f2a8
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larcore)
      # redmine parent
      PARENT=112fb9a3f466fe835a304eb74c2440fc87f03d64
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    lardata)
      # redmine parent
      PARENT=8874cd14ca56e620be090e4b34468b6052d1e5e3
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larevt)
      # redmine parent
      PARENT=4a9cbe630ca43151c3a1e3097e1802efbc03dd5d
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    lareventdisplay)
      # redmine parent
      PARENT=f0fb83f0ab0922522f4af5dd8383e9c694dd3817
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larexamples)
      # redmine parent
      PARENT=caae4c6c649753832de0d3e5fa396f6f600e4c7a
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larpandora)
      # redmine parent
      PARENT=68840d9292d5bd15a728e987b7aa678befd80661
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larreco)
      # redmine parent
      PARENT=9de1fb03f1445b90e9db65d266d3e58ed6527d18
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larsim)
      #git filter-branch -f --index-filter 'git rm --cached --ignore-unmatch *.root *.log' HEAD
      # redmine parent
      PARENT=0558fe7a5d9e05ad19d4e4875ad5ab6a6ab56b12
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larsoft)
      # redmine parent
      PARENT=961edb6c5b2485e13aea9f367d1b2e745bb20315
      git branch --contains $PARENT HEAD && graftit $PARENT
      ;;
    larcorealg)
      git tag -d v00_01_00a
      # redmine parent
      PARENT=112fb9a3f466fe835a304eb74c2440fc87f03d64
      PARENT2=bf44f9c88eb2cc2551e1418781d0dbb4df44539c
      git branch --contains $PARENT HEAD && graftit $PARENT
      git branch --contains $PARENT2 HEAD && graftit $PARENT2
      ;;
    lardataobj)
      git filter-branch -f --index-filter 'git rm --cached --ignore-unmatch *.root *.log' HEAD
      ;;
    lar*)
      # Don't truncate history of the remaining lar* repos
      PARENT="" 
      ;;
    *)
      # Don't truncate history if no match found
      echo "will not truncate history for $1"
      PARENT=""
      ;;
  esac
}

dir=$(basename $PWD)
filterit $dir
